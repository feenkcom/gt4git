"
I describe manifests and discover linked worktrees in a configured central bare-repository cache. Set cacheDirectory: and defaultManifest: explicitly; GT_GITREPS_CACHE supplies the initial cache when set. Plain new retains that behavior. autoConfigured opts into explicit/environment/current-image-worktree cache resolution and the sibling gt-gitreps-manifest.tsv convention. autoConfigureIn:environment: injects discovery inputs. Configuration evidence retains provenance, common-directory paths and rejected layouts or ambiguities; no manifest is generated or migrated. Queries and inspector views only read local state. Filters use GT regex syntax and invalid patterns signal descriptive errors. registrations preserves every Git registration, including collisions, missing checkouts and foreign checkouts. registeredWorktrees and registeredWorktreesMatching: return one representative per checkout path, sorted by path. Workspaces and the Worktrees view preserve all registrations for inspection. repositoriesIn:matching: additionally checks actual Git common-directory ownership. Discovery never fetches or prunes.

createIn:manifest:bootstrap:force: prepares local caches and checkouts, attaching image branches unless bootstrap is true. attachIn:manifest: and releaseBootstrapIn:manifest: preserve checkout files and index. Convenience selectors use the configured manifest and force defaults to false. These operations return GtGitImageWorktreeOperationResult with completed, skipped and failed phase records, retaining exceptions and partial progress. A failure is not a rollback; inspect its records before retrying. Manifest and existing central repositories are preflighted before per-entry work; preparation and transition failures are collected across entries. Creation only attaches when every preparation succeeded.

withCacheLockDo: holds the Linux flock on .build.lock across a caller's entire bootstrap/install/release/attach scope. Nested scopes on the same manager and Smalltalk process reuse ownership; other processes must acquire their own lock. File descriptors are close-on-exec and always closed when leaving a scope. GT_GITREPS_LOCK_HELD is deliberately ignored: inherited shell ownership and shell-to-image handoff are not implemented. Do not enter a second manager's lock for the same cache inside an existing scope. Linux libc, readlink --zero and mv -Tn are required. Relative link targets and unusual path characters are preserved.

removeFrom:repositories:force:deleteBranches: removes linked checkouts in an existing image. A nil or empty selection means every owner/repo checkout containing a .git file; explicit paths must all exist and belong to their expected cache repositories. removeBranch:repositories:force:deleteBranches: selects Git registrations on any valid local branch, including missing checkout directories. Its nil or empty repository selection means every bare cache repository; branch-only deletion is supported when deleteBranches is true. Both modes preflight every selected repository and checkout before any removal. Dirty status is strict, including EOL-only differences. Force never bypasses repository ownership or Git worktree locks. Branch deletion defaults to false and is skipped for a repository whose worktree removal failed. Cleanup removes only empty owner/gitreps parents within the recognized layout, preserving image directories and symlink/nonempty parents.

recreate:in:manifest:force: validates the complete manifest syntax and selected entry's central ownership/origin, then strictly preflights the existing checkout before replacing it. The retained image branch tip is preferred without fetching or rewinding it; only its absence uses cache preparation and the manifest ref. All mutations reuse withCacheLockDo:. Operation results expose workspaces for affected images, retaining directory snapshots after the last registration is removed. Refresh still scans the configured cache: unrelated invalid repositories can produce a separate refresh failure after selected recreation completed; original operation records are retained.

pullOriginFor:in:manifest: and pushOriginFor:in:manifest: integrate one owner/repo checkout on its expected image branch under the cache lock, returning operation results. Integration resolution shares GtGitRepository behavior: recorded gtIntegrationRef, otherwise explicit origin tracking, otherwise the manifest origin branch. Invalid or ambiguous explicit configuration fails rather than falling back. Pull from pins falls back to the locally recorded symbolic origin/HEAD after explicit settings and origin-branch manifest fallback. Push uses the same explicit integration, tracking, manifest and recorded origin-default resolution as pull. HEAD and image destinations are rejected. Only the selected central repository is preflighted, while complete manifest syntax is validated.

Pull uses the registered Iceberg working copy when that checkout has loaded packages, or a Lepiter-aware working copy when it has loaded databases. Registered but unloaded repositories and other-image checkouts use a strict-clean filesystem merge. An unregistered checkout with a loaded Lepiter database initializes its transient reference commit from HEAD. Filesystem merge conflicts remain in the checkout for inspection and resolution; results retain the failure and do not promise rollback. Push delegates to the shared detached temporary-worktree integration behavior, publishing committed history to the non-image origin branch while preserving the original checkout branch, raw index and files. Temporary integration worktrees are removed on exit.
"
Class {
	#name : #GtGitImageWorktrees,
	#superclass : #Object,
	#instVars : [
		'cacheDirectory',
		'defaultManifest',
		'lockOwner',
		'lockDescriptor',
		'lockedCache',
		'operationResults',
		'operationAnnouncer',
		'operationLock',
		'cacheConfigurationOrigin',
		'manifestConfigurationOrigin',
		'configurationEvidence'
	],
	#category : #'GToolkit4Git-Model'
}

{ #category : #'auto configuration' }
GtGitImageWorktrees class >> autoConfigured [
	^ self new autoConfigure.
]

{ #category : #locking }
GtGitImageWorktrees >> acquireCacheLock: descriptor using: library [
	| errorNumber |
	[ (library flock: descriptor operation: 6) = 0 ifTrue: [ ^ self. ].
	errorNumber := library errorNumber.
	errorNumber = 11
		ifFalse: [ self error: 'Cannot acquire cache lock (errno ' , errorNumber asString , ')'. ].
	(Delay forMilliseconds: 25) wait. ] repeat.
]

{ #category : #'contextual operations' }
GtGitImageWorktrees >> addContextualOperationsTo: aView [
	aView dynamicContextItems: [ :element :item | item contextualMenuActions. ].
	^ aView.
]

{ #category : #announcing }
GtGitImageWorktrees >> announceChanged [
	self announcer announce: GtGitImageWorktreesChanged new.
]

{ #category : #accessing }
GtGitImageWorktrees >> announcer [
	^ operationAnnouncer ifNil: [ operationAnnouncer := Announcer new. ].
]

{ #category : #operations }
GtGitImageWorktrees >> attachIn: imagePath [
	^ self attachIn: imagePath manifest: self configuredManifest.
]

{ #category : #operations }
GtGitImageWorktrees >> attachIn: imagePath manifest: manifestPath [
	^ self
		runOperation: #attach
		in: imagePath
		manifest: manifestPath
		creating: false
		do: [ :entries :workspace :result | 
			self
				transitionEntries: entries
				workspace: workspace
				result: result
				release: false. ].
]

{ #category : #'auto configuration' }
GtGitImageWorktrees >> autoConfigurationCandidatesIn: imagePath [
	| candidates source checkouts |
	candidates := Set new.
	[ source := self autoConfigurationSourceIn: imagePath.
	configurationEvidence add: #source -> source.
	checkouts := self generationCheckoutsIn: source.
	checkouts
		do: [ :association | 
			| checkout common candidate expected |
			checkout := association value.
			(checkout / '.git') isFile
				ifTrue: [ [ common := self
							normalizedDirectory: (self
									gitTextAt: checkout
									args: #('rev-parse' '--path-format=absolute' '--git-common-dir')).
					configurationEvidence add: association key -> common.
					candidate := common parent parent.
					expected := self normalizedDirectory: candidate / association key.
					((self gitTextAt: common args: #('rev-parse' '--is-bare-repository'))
						= 'true' and: [ common = expected. ])
						ifTrue: [ candidates add: candidate. ]
						ifFalse: [ self error: 'Unrecognized bare cache layout for ' , association key. ]. ]
						on: Error
						do: [ :error | configurationEvidence add: #error -> error messageText. ]. ]
				ifFalse: [ configurationEvidence add: #ordinaryCheckout -> checkout. ]. ]. ]
		on: Error
		do: [ :error | configurationEvidence add: #error -> error messageText. ].
	^ candidates.
]

{ #category : #'auto configuration' }
GtGitImageWorktrees >> autoConfigurationSourceIn: imagePath [
	| directory worktrees |
	directory := self normalizedDirectory: imagePath.
	worktrees := directory / 'gitreps'.
	worktrees isDirectory ifTrue: [ ^ self normalizedDirectory: worktrees. ].
	^ self generationSourceIn: directory.
]

{ #category : #'auto configuration' }
GtGitImageWorktrees >> autoConfigure [
	^ self
		autoConfigureIn: Smalltalk imageDirectory
		environment: OSEnvironment current.
]

{ #category : #'auto configuration' }
GtGitImageWorktrees >> autoConfigureIn: imagePath environment: environment [
	| environmentCache candidates |
	lockOwner
		ifNotNil: [ self error: 'Cannot auto-configure while a cache lock is held'. ].
	(cacheDirectory notNil and: [ cacheConfigurationOrigin isNil. ])
		ifTrue: [ cacheConfigurationOrigin := #explicit. ].
	(defaultManifest notNil and: [ manifestConfigurationOrigin isNil. ])
		ifTrue: [ manifestConfigurationOrigin := #explicit. ].
	configurationEvidence := OrderedCollection new.
	cacheConfigurationOrigin = #explicit
		ifFalse: [ environmentCache := environment at: 'GT_GITREPS_CACHE' ifAbsent: [ ''. ].
			environmentCache
				ifNotEmpty: [ self cacheDirectory: environmentCache.
					cacheConfigurationOrigin := #environment. ]
				ifEmpty: [ cacheDirectory := nil.
					cacheConfigurationOrigin := nil.
					candidates := self autoConfigurationCandidatesIn: imagePath.
					((configurationEvidence noneSatisfy: [ :each | each key = #error. ])
						and: [ candidates size = 1. ])
						ifTrue: [ self cacheDirectory: candidates anyOne.
							cacheConfigurationOrigin := #worktrees. ].
					candidates size > 1
						ifTrue: [ configurationEvidence
								add: #error -> 'Several central caches found; configure cacheDirectory: explicitly'. ]. ]. ].
	manifestConfigurationOrigin = #explicit
		ifFalse: [ defaultManifest := cacheDirectory
					ifNotNil: [ cacheDirectory parent / 'gt-gitreps-manifest.tsv'. ].
			manifestConfigurationOrigin := defaultManifest ifNotNil: [ #convention. ]. ].
	^ self.
]

{ #category : #validation }
GtGitImageWorktrees >> bareDirectoryForPath: aPath [
	| directory |
	self validateRepositoryPath: aPath.
	directory := self normalizedDirectory: self cacheDirectory / aPath.
	directory isDirectory
		ifFalse: [ self error: 'Central repository does not exist: ' , directory fullName. ].
	(self gitTextAt: directory args: #('rev-parse' '--is-bare-repository'))
		= 'true'
		ifFalse: [ self error: 'Not a bare Git repository: ' , directory fullName. ].
	^ directory.
]

{ #category : #accessing }
GtGitImageWorktrees >> branches [
	^ self branchesFrom: self registrations.
]

{ #category : #accessing }
GtGitImageWorktrees >> branchesFrom: aCollection [
	| grouped |
	grouped := (aCollection select: [ :each | each branch notNil. ])
			groupedBy: #branch.
	^ (grouped keys sorted
		collect: [ :each | 
			GtGitImageWorktreeBranch new
				manager: self;
				branch: each;
				registrations: (grouped at: each);
				yourself. ]) asArray.
]

{ #category : #accessing }
GtGitImageWorktrees >> cacheDirectory [
	^ cacheDirectory ifNil: [ self error: 'Configure a central cache directory'. ].
]

{ #category : #accessing }
GtGitImageWorktrees >> cacheDirectory: aPath [
	| normalized |
	normalized := self normalizedDirectory: aPath.
	(lockOwner notNil and: [ normalized ~= lockedCache. ])
		ifTrue: [ self error: 'Cannot change cache directory while its lock is held'. ].
	cacheDirectory := normalized.
	cacheConfigurationOrigin := #explicit.
]

{ #category : #magritte }
GtGitImageWorktrees >> cacheDirectoryDescription [
	<magritteDescription>
	^ MAStringDescription new
		accessor: #cacheDirectoryPath;
		label: 'Central cache directory';
		priority: 1;
		yourself.
]

{ #category : #accessing }
GtGitImageWorktrees >> cacheDirectoryPath [
	^ cacheDirectory ifNil: [ ''. ] ifNotNil: [ cacheDirectory fullName. ].
]

{ #category : #accessing }
GtGitImageWorktrees >> cacheDirectoryPath: aString [
	aString
		ifEmpty: [ lockOwner
				ifNotNil: [ self error: 'Cannot clear cache directory while its lock is held'. ].
			cacheDirectory := nil.
			cacheConfigurationOrigin := nil. ]
		ifNotEmpty: [ self cacheDirectory: aString. ].
	self announceChanged.
]

{ #category : #validation }
GtGitImageWorktrees >> checkBranch: branch for: checkout at: commit repository: repository entry: entry [
	| ref previous |
	ref := 'refs/heads/' , branch.
	((self worktreesAt: repository entry: entry)
		anySatisfy: [ :each | 
			each branch = ref
				and: [ (self normalizedDirectory: each checkoutDirectory)
						~= (self normalizedDirectory: checkout). ]. ])
		ifTrue: [ self error: 'Build branch is checked out elsewhere: ' , branch. ].
	previous := self commitFor: ref in: repository.
	previous
		ifNotNil: [ (self
				gitSucceedsAt: repository
				args: {'merge-base'.
						'--is-ancestor'.
						previous.
						commit}) ifFalse: [ self error: 'Build branch has diverged: ' , branch. ]. ].
	^ previous.
]

{ #category : #private }
GtGitImageWorktrees >> checkoutAt: checkout belongsTo: repository [
	^ GtGitImageRegisteredWorktree new
		centralDirectory: repository;
		checkoutDirectory: checkout;
		isOwnedCheckout.
]

{ #category : #cleanup }
GtGitImageWorktrees >> cleanupCheckoutParents: checkout repositoryPath: repositoryPath [
	| parts owner root |
	parts := repositoryPath splitOn: $/.
	owner := checkout parent.
	root := owner parent.
	(root basename = 'gitreps'
		and: [ owner basename = parts first
				and: [ checkout basename = parts second
						and: [ root isSymlink not and: [ owner isSymlink not. ]. ]. ]. ])
		ifTrue: [ self removeEmptyDirectory: owner.
			self removeEmptyDirectory: root. ].
]

{ #category : #cleanup }
GtGitImageWorktrees >> cleanupParentsOf: registration [
	^ self
		cleanupCheckoutParents: registration checkoutDirectory
		repositoryPath: registration repositoryPath.
]

{ #category : #private }
GtGitImageWorktrees >> commitFor: aRef in: aDirectory [
	^ [ self
		gitTextAt: aDirectory
		args: {'rev-parse'.
				'--verify'.
				'--quiet'.
				aRef , '^{commit}'}. ]
		on: GtGitCliCommandError
		do: [ :error | error exitCode = 1 ifTrue: [ nil. ] ifFalse: [ error pass. ]. ].
]

{ #category : #configuration }
GtGitImageWorktrees >> configurationCopy [
	| copy |
	copy := self shallowCopy.
	copy resetOperationState.
	^ copy.
]

{ #category : #'auto configuration' }
GtGitImageWorktrees >> configurationEvidence [
	| rows |
	rows := OrderedCollection new.
	rows
		add: #cacheOrigin -> cacheConfigurationOrigin;
		add: #cache -> cacheDirectory;
		add: #manifestOrigin -> manifestConfigurationOrigin;
		add: #manifest -> defaultManifest.
	(defaultManifest isKindOf: FileReference)
		ifTrue: [ rows add: #manifestExists -> defaultManifest exists. ].
	configurationEvidence ifNotNil: [ rows addAll: configurationEvidence. ].
	^ rows.
]

{ #category : #private }
GtGitImageWorktrees >> configuredManifest [
	^ defaultManifest ifNil: [ self error: 'Configure a default manifest'. ].
]

{ #category : #operations }
GtGitImageWorktrees >> createIn: imagePath [
	^ self
		createIn: imagePath
		manifest: self configuredManifest
		bootstrap: false
		force: false.
]

{ #category : #operations }
GtGitImageWorktrees >> createIn: imagePath bootstrap: bootstrap [
	^ self
		createIn: imagePath
		manifest: self configuredManifest
		bootstrap: bootstrap
		force: false.
]

{ #category : #operations }
GtGitImageWorktrees >> createIn: imagePath manifest: manifestPath bootstrap: bootstrap force: force [
	^ self
		runOperation: #create
		in: imagePath
		manifest: manifestPath
		creating: true
		do: [ :entries :workspace :result | 
			entries
				do: [ :entry | 
					(self
						performEntry: entry
						phase: #cache
						result: result
						do: [ self prepareCacheFor: entry. ])
						ifTrue: [ self
								performEntry: entry
								phase: #prepare
								result: result
								do: [ self
										prepareWorktreeFor: entry
										workspace: workspace
										force: force. ]. ]
						ifFalse: [ result
								record: entry
								phase: #prepare
								status: #skipped
								value: 'Cache preparation failed'. ]. ].
			bootstrap
				ifFalse: [ result isSuccess
						ifTrue: [ self
								transitionEntries: entries
								workspace: workspace
								result: result
								release: false. ]
						ifFalse: [ entries
								do: [ :entry | 
									result
										record: entry
										phase: #attach
										status: #skipped
										value: 'Preparation failed'. ]. ]. ]. ].
]

{ #category : #accessing }
GtGitImageWorktrees >> defaultManifest [
	^ defaultManifest.
]

{ #category : #accessing }
GtGitImageWorktrees >> defaultManifest: anObject [
	defaultManifest := anObject.
	manifestConfigurationOrigin := anObject
			ifNil: [ nil. ]
			ifNotNil: [ #explicit. ].
]

{ #category : #magritte }
GtGitImageWorktrees >> defaultManifestDescription [
	<magritteDescription>
	^ MAStringDescription new
		accessor: #defaultManifestPath;
		label: 'Default manifest file';
		priority: 2;
		yourself.
]

{ #category : #accessing }
GtGitImageWorktrees >> defaultManifestPath [
	^ defaultManifest
		ifNil: [ ''. ]
		ifNotNil: [ defaultManifest asFileReference fullName. ].
]

{ #category : #accessing }
GtGitImageWorktrees >> defaultManifestPath: aString [
	self
		defaultManifest: (aString ifEmpty: [ nil. ] ifNotEmpty: [ aString asFileReference. ]).
	self announceChanged.
]

{ #category : #validation }
GtGitImageWorktrees >> fallbackRefNamesFor: entry workspace: workspace [
	| refs |
	refs := OrderedCollection with: 'refs/heads/' , entry bootstrapBranch.
	entry bootstrapAlias ifNotEmpty: [ :alias | refs add: 'refs/heads/' , alias. ].
	refs add: 'refs/heads/' , workspace imageBranch.
	^ refs asSet asArray sorted.
]

{ #category : #queries }
GtGitImageWorktrees >> filter: aCollection matching: aPattern by: aBlock [
	| regex |
	aPattern isEmptyOrNil ifTrue: [ ^ aCollection. ].
	regex := [ aPattern asRegex. ]
			on: Error
			do: [ :error | self error: 'Invalid GT regex: ' , aPattern , ' (' , error messageText , ')'. ].
	^ aCollection select: [ :each | regex search: (aBlock value: each). ].
]

{ #category : #operations }
GtGitImageWorktrees >> generateManifestFrom: sourcePath to: outputPath [
	^ self
		generateManifestFrom: sourcePath
		to: outputPath
		base: nil.
]

{ #category : #operations }
GtGitImageWorktrees >> generateManifestFrom: sourcePath to: outputPath base: basePath [
	| result checkouts entries baseEntries contents output |
	result := GtGitImageWorktreeOperationResult new
			operation: #generateManifest;
			yourself.
	(self
		performEntry: nil
		phase: #generate
		result: result
		do: [ baseEntries := basePath
					ifNil: [ #(). ]
					ifNotNil: [ self manifestEntriesFrom: basePath. ].
			checkouts := self
					generationCheckoutsIn: (self generationSourceIn: sourcePath).
			entries := checkouts
					collect: [ :association | 
						self
							generatedEntryFor: association key
							at: association value
							base: baseEntries. ].
			contents := self manifestContentsFor: entries.
			self parseManifest: contents.
			output := outputPath asFileReference asAbsolute.
			output := (self normalizedDirectory: output parent) / output basename.
			self validateManifestOutput: output checkouts: checkouts.
			entries. ])
		ifTrue: [ self
				performEntry: nil
				phase: #publish
				result: result
				do: [ self publishManifestContents: contents to: output. ]. ].
	^ result.
]

{ #category : #private }
GtGitImageWorktrees >> generatedEntryFor: path at: checkout base: baseEntries [
	| origin known ref alias entry |
	origin := self gitTextAt: checkout args: #('remote' 'get-url' 'origin').
	self validateManifestField: origin.
	origin ifEmpty: [ self error: 'Empty origin for: ' , path. ].
	known := baseEntries
			detect: [ :each | each repositoryPath = path. ]
			ifNone: [ nil. ].
	known
		ifNotNil: [ known originUrl = origin
				ifFalse: [ self error: 'Remote changed for: ' , path. ].
			ref := known buildRef.
			alias := known bootstrapAlias. ]
		ifNil: [ ref := self inferredBuildRefAt: checkout path: path.
			alias := ''. ].
	(path = 'feenkcom/gtoolkit-objectclipboard'
		and: [ ref = 'refs/remotes/origin/main' and: [ alias isEmpty. ]. ])
		ifTrue: [ alias := 'master'. ].
	entry := GtGitImageWorktreeManifestEntry new
			repositoryPath: path;
			originUrl: origin;
			buildRef: ref;
			bootstrapAlias: alias;
			yourself.
	self validateEntry: entry.
	^ entry.
]

{ #category : #private }
GtGitImageWorktrees >> generationCheckoutsIn: directory [
	| checkouts |
	checkouts := OrderedCollection new.
	directory directories
		do: [ :owner | 
			owner directories
				do: [ :checkout | 
					| marker path |
					marker := checkout / '.git'.
					(marker isFile or: [ marker isDirectory. ])
						ifTrue: [ path := owner basename , '/' , checkout basename.
							self validateRepositoryPath: path.
							checkouts add: path -> checkout. ]. ]. ].
	checkouts
		ifEmpty: [ self error: 'No Git repositories found in: ' , directory fullName. ].
	^ checkouts asArray sorted: [ :a :b | a key < b key. ].
]

{ #category : #private }
GtGitImageWorktrees >> generationSourceIn: sourcePath [
	| directory installed local |
	directory := self normalizedDirectory: sourcePath.
	installed := directory / 'glamoroustoolkit' / 'pharo-local' / 'iceberg'.
	local := directory / 'pharo-local' / 'iceberg'.
	installed isDirectory
		ifTrue: [ directory := self normalizedDirectory: installed. ]
		ifFalse: [ local isDirectory ifTrue: [ directory := self normalizedDirectory: local. ]. ].
	directory isDirectory
		ifFalse: [ self error: 'Iceberg directory does not exist: ' , directory fullName. ].
	^ directory.
]

{ #category : #private }
GtGitImageWorktrees >> git [
	^ IceGitCliRepository on: FileSystem disk workingDirectory.
]

{ #category : #private }
GtGitImageWorktrees >> gitRawAt: aDirectory args: arguments [
	| executor |
	executor := IceGitCliPlatform current executor.
	executor repository: (IceGitCliRepository on: aDirectory).
	^ executor runGitRawWithArgs: arguments for: thisContext sender selector.
]

{ #category : #private }
GtGitImageWorktrees >> gitSucceedsAt: aDirectory args: arguments [
	[ self gitRawAt: aDirectory args: arguments. ]
		on: GtGitCliCommandError
		do: [ :error | 
			error exitCode = 1 ifTrue: [ ^ false. ].
			error pass. ].
	^ true.
]

{ #category : #private }
GtGitImageWorktrees >> gitTextAt: aDirectory args: arguments [
	| text |
	text := (self gitRawAt: aDirectory args: arguments) utf8Decoded.
	^ (text isNotEmpty and: [ text last = Character lf. ])
		ifTrue: [ text allButLast. ]
		ifFalse: [ text. ].
]

{ #category : #'gt - actions' }
GtGitImageWorktrees >> gtActionCreateFor: anAction [
	<gtAction>
	^ anAction button
		label: 'Create image worktrees';
		priority: 2;
		tooltip: 'Choose a destination and review bootstrap and Force options before creating worktrees';
		action: [ :button | button phlow spawnObject: (self operationRequestFor: #create). ].
]

{ #category : #'gt-actions' }
GtGitImageWorktrees >> gtActionGenerateManifestFor: anAction [
	<gtAction>
	^ anAction button
		label: 'Generate manifest';
		priority: 3;
		tooltip: 'Choose source checkouts, output and an optional base manifest before generating';
		action: [ :button | button phlow spawnObject: (self operationRequestFor: #generate). ].
]

{ #category : #'auto configuration' }
GtGitImageWorktrees >> gtConfigurationEvidenceFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Configuration evidence';
		priority: 21;
		question: 'Where did the cache and manifest configuration come from, and why was discovery accepted or rejected?';
		items: [ self configurationEvidence. ];
		column: 'Evidence' text: #key;
		column: 'Value'
			text: [ :each | each value ifNil: [ 'Unconfigured'. ] ifNotNil: [ :value | value asString. ]. ];
		send: #value;
		updateWhen: GtGitImageWorktreesChanged in: [ self announcer. ].
]

{ #category : #'gt - views' }
GtGitImageWorktrees >> gtDetachedWorktreesFor: aView [
	<gtView>
	cacheDirectory isNil ifTrue: [ ^ aView empty. ].
	^ aView columnedList
		title: 'Detached worktrees';
		priority: 11;
		question: 'Which registrations have detached HEADs?';
		items: [ cacheDirectory isDirectory
				ifTrue: [ self registrations select: [ :each | each branch isNil. ]. ]
				ifFalse: [ #(). ]. ];
		column: 'Repository' text: #repositoryPath;
		column: 'Checkout' text: [ :each | each checkoutDirectory fullName. ];
		column: 'Commit' text: [ :each | each head ifNil: [ ''. ]. ];
		column: 'Exists' text: #exists;
		column: 'Owned checkout' text: #isOwnedCheckout;
		send: #yourself;
		updateWhen: GtGitImageWorktreesChanged in: [ self announcer. ].
]

{ #category : #views }
GtGitImageWorktrees >> gtImagesFor: aView [
	<gtView>
	cacheDirectory isNil ifTrue: [ ^ aView empty. ].
	^ self
		addContextualOperationsTo: (aView columnedList
				title: 'Images';
				priority: 5;
				question: 'Which image workspaces are registered, and which directories are missing?';
				items: [ cacheDirectory isDirectory ifTrue: [ self workspaces. ] ifFalse: [ #(). ]. ];
				column: 'Image' text: [ :each | each directory fullName. ];
				column: 'Exists' text: #exists;
				column: 'Repositories' text: [ :each | each worktrees size. ];
				updateWhen: GtGitImageWorktreesChanged in: [ self announcer. ]).
]

{ #category : #'gt-views' }
GtGitImageWorktrees >> gtIssuesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Issues';
		priority: 12;
		question: 'Which registrations are missing, foreign, colliding, locked or prunable?';
		items: [ self issues. ];
		column: 'Issue' text: [ :each | each at: #kind. ];
		column: 'Repository'
			text: [ :each | (each at: #registration) repositoryPath. ];
		column: 'Checkout'
			text: [ :each | (each at: #registration) checkoutDirectory fullName. ];
		column: 'Details' text: [ :each | each at: #details. ];
		send: [ :each | each at: #registration. ];
		updateWhen: GtGitImageWorktreesChanged in: [ self announcer. ].
]

{ #category : #'gt-views' }
GtGitImageWorktrees >> gtMagritteFor: aView [
	<gtView>
	^ aView explicit
		title: 'Configuration';
		priority: 20;
		question: 'Which cache and default manifest seed newly configured operations?';
		stencil: [ self asGtMagritteViewModel asElement margin: (BlInsets all: 10). ].
]

{ #category : #views }
GtGitImageWorktrees >> gtManifestFor: aView [
	<gtView>
	defaultManifest ifNil: [ ^ aView empty. ].
	^ aView columnedList
		title: 'Manifest';
		priority: 15;
		question: 'Which build refs and bootstrap aliases are intended?';
		items: [ self manifestEntries. ];
		column: 'Repository' text: #repositoryPath;
		column: 'Origin' text: #originUrl;
		column: 'Build ref' text: #buildRef;
		column: 'Bootstrap alias' text: #bootstrapAlias;
		updateWhen: GtGitImageWorktreesChanged in: [ self announcer. ].
]

{ #category : #'gt-views' }
GtGitImageWorktrees >> gtResultsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Results';
		priority: 2;
		question: 'What happened during operations launched from this manager?';
		items: [ self operationResults. ];
		column: 'Operation' text: #operation;
		column: 'Succeeded' text: #isSuccess;
		column: 'Partial' text: #isPartial;
		column: 'Failed phases' text: [ :each | each failed size. ];
		updateWhen: GtGitImageWorktreesChanged in: [ self announcer. ].
]

{ #category : #views }
GtGitImageWorktrees >> gtWorktreesFor: aView [
	<gtView>
	| view |
	cacheDirectory isNil ifTrue: [ ^ aView empty. ].
	view := aView list
			title: 'Worktrees';
			priority: 1;
			question: 'Which branches have registered worktrees, and which contextual operations are available?';
			items: [ cacheDirectory isDirectory ifTrue: [ self branches. ] ifFalse: [ #(). ]. ];
			itemText: #branch;
			send: #yourself;
			updateWhen: GtGitImageWorktreesChanged in: [ self announcer. ].
	^ self addContextualOperationsTo: view.
]

{ #category : #validation }
GtGitImageWorktrees >> hasDisallowedChangesAt: checkout [
	(self gitSucceedsAt: checkout args: #('diff' '--cached' '--quiet'))
		ifFalse: [ ^ true. ].
	(self gitSucceedsAt: checkout args: #('diff' '--ignore-space-at-eol' '--quiet'))
		ifFalse: [ ^ true. ].
	^ (self
		gitRawAt: checkout
		args: #('ls-files' '--others' '--exclude-standard' '-z')) isNotEmpty.
]

{ #category : #selection }
GtGitImageWorktrees >> imageRegistrationsIn: workspace paths: paths [
	| result selections |
	selections := paths
			collect: [ :path | path -> (self bareDirectoryForPath: path). ].
	result := OrderedCollection new.
	selections
		do: [ :selection | 
			| checkout matching |
			checkout := self
					normalizedDirectory: workspace gitrepsDirectory / selection key.
			matching := (self registrationsForSelection: selection)
					select: [ :each | (self normalizedDirectory: each checkoutDirectory) = checkout. ].
			matching isEmpty
				ifTrue: [ self error: 'No linked registration for: ' , checkout fullName. ].
			result addAll: matching. ].
	^ self uniqueRegistrations: result.
]

{ #category : #selection }
GtGitImageWorktrees >> imageRepositoryPathsIn: workspace requested: requested [
	| root paths |
	(requested notNil and: [ requested isNotEmpty. ])
		ifTrue: [ requested isString
				ifTrue: [ self error: 'Repository selection must be a collection of owner/repo paths'. ].
			requested do: [ :each | self validateRepositoryPath: each. ].
			^ requested asSet asArray sorted. ].
	paths := OrderedCollection new.
	root := workspace gitrepsDirectory.
	root isDirectory
		ifTrue: [ root directories
				do: [ :owner | 
					owner directories
						do: [ :checkout | 
							(checkout / '.git') isFile
								ifTrue: [ paths add: owner basename , '/' , checkout basename. ]. ]. ]. ].
	paths do: [ :each | self validateRepositoryPath: each. ].
	^ paths asArray sorted.
]

{ #category : #private }
GtGitImageWorktrees >> inferredBuildRefAt: checkout path: path [
	| branch tags metacelloRef |
	branch := [ self gitTextAt: checkout args: #('symbolic-ref' '--quiet' 'HEAD'). ]
			on: GtGitCliCommandError
			do: [ :error | 
				error exitCode = 1 ifFalse: [ error pass. ].
				nil. ].
	branch
		ifNotNil: [ (branch beginsWith: 'refs/heads/')
				ifFalse: [ self error: 'Cannot infer a branch for: ' , path. ].
			branch := branch allButFirst: 'refs/heads/' size.
			(branch beginsWith: 'gt-images/')
				ifTrue: [ self
						error: 'Cannot infer the original ref from image branch ' , branch , ' for ' , path
								, '; supply a base manifest'. ].
			(self
				gitSucceedsAt: checkout
				args: {'show-ref'.
						'--verify'.
						'--quiet'.
						'refs/remotes/origin/' , branch})
				ifFalse: [ self error: 'No origin branch for: ' , path , ' (' , branch , ')'. ].
			^ 'refs/remotes/origin/' , branch. ].
	tags := (self gitTextAt: checkout args: #('tag' '--points-at' 'HEAD')) lines
			reject: #isEmpty.
	tags size > 1
		ifTrue: [ metacelloRef := self
					metacelloBuildRefAt: checkout
					path: path
					tags: tags.
			metacelloRef ifNotNil: [ ^ metacelloRef. ]. ].
	tags size = 1
		ifFalse: [ self
				error: 'Select a ref for ' , path , ' (' , tags size asString
						, ' matching tags); supply a base manifest'. ].
	^ 'refs/tags/' , tags first.
]

{ #category : #initialization }
GtGitImageWorktrees >> initialize [
	super initialize.
	(OSEnvironment current at: 'GT_GITREPS_CACHE' ifAbsent: [ ''. ])
		ifNotEmpty: [ :path | 
			self cacheDirectory: path.
			cacheConfigurationOrigin := #environment. ].
]

{ #category : #private }
GtGitImageWorktrees >> integrateOriginFor: repositoryPath in: imagePath manifest: manifestPath pushing: pushing [
	^ self
		integrateOriginFor: repositoryPath
		in: imagePath
		manifest: manifestPath
		pushing: pushing
		expectedDestination: nil.
]

{ #category : #'integration operations' }
GtGitImageWorktrees >> integrateOriginFor: repositoryPath in: imagePath manifest: manifestPath pushing: pushing expectedDestination: expectedDestination [
	^ self
		runOperation: (pushing ifTrue: [ #pushOrigin. ] ifFalse: [ #pullOrigin. ])
		in: imagePath
		manifest: manifestPath
		creating: false
		centralEntries: [ :entries | 
			self validateRepositoryPath: repositoryPath.
			{entries
					detect: [ :each | each repositoryPath = repositoryPath. ]
					ifNone: [ self error: 'Repository missing from manifest: ' , repositoryPath. ]}. ]
		do: [ :entries :workspace :result | 
			| entry |
			entry := entries detect: [ :each | each repositoryPath = repositoryPath. ].
			self
				performEntry: entry
				phase: (pushing ifTrue: [ #push. ] ifFalse: [ #pull. ])
				result: result
				recordCompletion: pushing not
				do: [ | model ref fallback imageAware |
					model := self integrationRepositoryFor: entry workspace: workspace.
					fallback := (entry buildRef beginsWith: 'refs/remotes/origin/')
							ifTrue: [ entry buildRef. ]
							ifFalse: [ nil. ].
					ref := pushing
							ifTrue: [ model
									pushIntegrationRefForImageBranch: workspace imageBranch
									fallback: fallback
									ifUnavailable: [ :message | self error: message. ]. ]
							ifFalse: [ model
									pullIntegrationRefForImageBranch: workspace imageBranch
									fallback: fallback
									ifUnavailable: [ :message | self error: message. ]. ].
					(expectedDestination notNil and: [ ref ~= expectedDestination second. ])
						ifTrue: [ self
								error: (pushing
										ifTrue: [ 'Integration destination changed after review; no push was run.'. ]
										ifFalse: [ 'Integration destination changed after review; no pull was run.'. ]). ].
					pushing
						ifTrue: [ model
								pushImageBranch: workspace imageBranch
								integrationRef: ref
								expectedDestination: expectedDestination
								onPublished: [ :output | 
									result
										record: entry
										phase: #push
										status: #completed
										value: model. ]
								onCleanupFailure: [ :error :location | 
									result
										record: entry
										phase: #cleanup
										status: #failed
										value: (Dictionary new
												at: #error put: error;
												at: #temporaryDirectory put: location;
												yourself). ]. ]
						ifFalse: [ imageAware := ((IceRepository repositories
									includes: model repository)
									and: [ model repository hasLoadedPackages. ])
									or: [ model hasDatabase. ].
							model
								pullIntegrationRef: ref
								into: (imageAware
										ifTrue: [ model lepiterWorkingCopy. ]
										ifFalse: [ nil. ])
								expectedOrigin: (expectedDestination
										ifNotNil: [ expectedDestination first. ]). ].
					model announceRepositoryModified.
					model. ]. ].
]

{ #category : #private }
GtGitImageWorktrees >> integrationRepositoryFor: entry workspace: workspace [
	| checkout central registered repository model |
	checkout := workspace gitrepsDirectory / entry repositoryPath.
	central := self validateCentralFor: entry.
	((checkout / '.git') isFile
		and: [ self checkoutAt: checkout belongsTo: central. ])
		ifFalse: [ self error: 'Missing or foreign image checkout: ' , checkout fullName. ].
	(self gitTextAt: checkout args: #('symbolic-ref' '--quiet' 'HEAD'))
		= ('refs/heads/' , workspace imageBranch)
		ifFalse: [ self
				error: 'Checkout is not on the expected image branch: ' , workspace imageBranch. ].
	((self worktreesAt: central entry: entry)
		anySatisfy: [ :each | 
			each branch = ('refs/heads/' , workspace imageBranch)
				and: [ (self normalizedDirectory: each checkoutDirectory)
						~= (self normalizedDirectory: checkout). ]. ])
		ifTrue: [ self error: 'Image branch is checked out elsewhere: ' , workspace imageBranch. ].
	registered := IceRepository repositories
			detect: [ :each | 
				each isGitCliRepository
					and: [ each location notNil
							and: [ (self normalizedDirectory: each location)
									= (self normalizedDirectory: checkout). ]. ]. ]
			ifNone: [ nil. ].
	repository := registered ifNil: [ IceGitCliRepository on: checkout. ].
	model := GtGitRepository fromIcebergRepository: repository.
	(registered isNil and: [ model hasDatabase. ])
		ifTrue: [ repository workingCopy referenceCommit: repository headCommit. ].
	^ model.
]

{ #category : #queries }
GtGitImageWorktrees >> issues [
	| registrations groups issues |
	(cacheDirectory isNil or: [ cacheDirectory isDirectory not. ])
		ifTrue: [ ^ #(). ].
	registrations := self registrations.
	groups := registrations
			groupedBy: [ :each | self normalizedDirectory: each checkoutDirectory. ].
	issues := OrderedCollection new.
	registrations
		do: [ :registration | 
			| add |
			add := [ :kind :details | 
				issues
					add: {#kind -> kind.
							#details -> details.
							#registration -> registration} asDictionary. ].
			registration exists
				ifFalse: [ add
						value: 'Missing checkout'
						value: 'The registered checkout directory no longer exists'. ].
			(registration exists and: [ registration isOwnedCheckout not. ])
				ifTrue: [ add
						value: 'Foreign checkout'
						value: 'The checkout belongs to another Git common directory'. ].
			(groups at: (self normalizedDirectory: registration checkoutDirectory)) size
				> 1
				ifTrue: [ add value: 'Collision' value: 'Several registrations name this checkout path'. ].
			#('locked' 'prunable')
				do: [ :attribute | 
					registration attributes
						at: attribute
						ifPresent: [ :reason | add value: attribute capitalized value: reason. ]. ]. ].
	^ issues asArray.
]

{ #category : #magritte }
GtGitImageWorktrees >> magritteAcceptAction [
	<magritteActionDescription>
	^ MAActionDescription new
		label: 'Apply configuration';
		isLabelVisible: true;
		priority: 10;
		action: (GtMagritteAction new
				beInUIProcess;
				action: [ :model :button :memento :description | 
					memento commit.
					button phlow fireToolUpdateWish. ]);
		beEnabledOnValidAndInactiveOverallStatus;
		beToolbarAction;
		yourself.
]

{ #category : #private }
GtGitImageWorktrees >> manifestContentsFor: entries [
	^ String
		streamContents: [ :stream | 
			stream
				nextPutAll: '# Iceberg path';
				tab;
				nextPutAll: 'Git remote';
				tab;
				nextPutAll: 'Ref used by the build';
				tab;
				nextPutAll: 'Optional bootstrap alias';
				lf.
			entries
				do: [ :entry | 
					self validateEntry: entry.
					stream
						nextPutAll: entry repositoryPath;
						tab;
						nextPutAll: entry originUrl;
						tab;
						nextPutAll: entry buildRef;
						tab;
						nextPutAll: entry bootstrapAlias;
						lf. ]. ].
]

{ #category : #manifest }
GtGitImageWorktrees >> manifestEntries [
	defaultManifest ifNil: [ self error: 'Configure a default manifest'. ].
	^ self manifestEntriesFrom: defaultManifest.
]

{ #category : #manifest }
GtGitImageWorktrees >> manifestEntriesFrom: aPath [
	| file |
	file := aPath asFileReference.
	file isFile
		ifFalse: [ self error: 'Manifest does not exist: ' , file fullName. ].
	^ self parseManifest: file contents.
]

{ #category : #'private - manifest generation' }
GtGitImageWorktrees >> metacelloBuildRefAt: checkout path: path tags: tags [
	| origin originPath tag |
	origin := PureGitUrl
			with: (self gitTextAt: checkout args: #('remote' 'get-url' 'origin')).
	(origin isNetworkUrl and: [ origin hostname asLowercase = 'github.com'. ])
		ifFalse: [ ^ nil. ].
	originPath := origin ownerName , '/' , origin repositoryName.
	originPath asLowercase = path asLowercase ifFalse: [ ^ nil. ].
	tag := self
			metacelloTagFor: originPath
			matching: tags
			requests: self metacelloRepositoryRequests.
	^ tag ifNotNil: [ 'refs/tags/' , tag. ].
]

{ #category : #'private - manifest generation' }
GtGitImageWorktrees >> metacelloRepositoryRequests [
	| requests |
	requests := OrderedCollection new.
	MetacelloProjectRegistration registry registrations
		do: [ :registration | 
			registration repositoryDescriptions
				do: [ :description | requests add: registration projectName -> description. ]. ].
	(MetacelloProjectRegistration baselineClasses
		select: [ :baseline | baseline methods anySatisfy: [ :method | method hasPragmaNamed: #baseline. ]. ])
		do: [ :baseline | 
			[ (baseline project version: 'baseline') spec
				projectDo: [ :reference | 
					reference repositorySpecs
						do: [ :repository | requests add: baseline name -> repository description. ]. ]
				packageDo: [ :package |  ]
				groupDo: [ :group |  ]. ]
				on: Error
				do: [ :error | 
					self
						error: 'Cannot inspect Metacello baseline ' , baseline name , ': ' , error messageText. ]. ].
	^ requests.
]

{ #category : #'private - manifest generation' }
GtGitImageWorktrees >> metacelloTagFor: path matching: tags requests: requests [
	| versions evidence |
	versions := Set new.
	evidence := OrderedCollection new.
	requests
		do: [ :request | 
			| description repository |
			description := request value.
			(description beginsWith: 'github://')
				ifTrue: [ repository := MCGitHubRepository parseLocation: description version: nil.
					(repository projectPath asLowercase = path asLowercase
						and: [ description beginsWith: 'github://' , repository projectPath , ':'. ])
						ifTrue: [ repository projectVersion
								ifNotEmpty: [ versions add: repository projectVersion.
									evidence add: request. ]. ]. ]. ].
	versions ifEmpty: [ ^ nil. ].
	versions size = 1
		ifFalse: [ self
				error: 'Conflicting Metacello refs for ' , path , ': ' , evidence printString
						, '; supply a base manifest'. ].
	^ (tags includes: versions anyOne)
		ifTrue: [ versions anyOne. ]
		ifFalse: [ nil. ].
]

{ #category : #paths }
GtGitImageWorktrees >> normalizedDirectory: aPath [
	^ self normalizedDirectory: aPath asFileReference asAbsolute depth: 0.
]

{ #category : #paths }
GtGitImageWorktrees >> normalizedDirectory: aReference depth: aDepth [
	| resolved |
	aDepth > 64
		ifTrue: [ self error: 'Too many symbolic links in directory path'. ].
	resolved := aReference fileSystem root.
	aReference path segments
		do: [ :segment | 
			segment = '..'
				ifTrue: [ resolved := resolved parent. ]
				ifFalse: [ segment = '.'
						ifFalse: [ resolved := resolved / segment.
							resolved isSymlink
								ifTrue: [ resolved := self
											normalizedDirectory: (self symbolicLinkTarget: resolved)
											depth: aDepth + 1. ]. ]. ]. ].
	^ resolved.
]

{ #category : #private }
GtGitImageWorktrees >> operationLock [
	^ operationLock ifNil: [ operationLock := Mutex new. ].
]

{ #category : #operations }
GtGitImageWorktrees >> operationRequestFor: aSymbol [
	^ (aSymbol
		caseOf: {[ #create. ] -> [ GtGitImageWorktreeCreateOperation new. ].
				[ #generate. ] -> [ GtGitImageWorktreeGenerateOperation new. ]}
		otherwise: [ GtGitImageWorktreeOperation new. ])
		manager: self;
		operation: aSymbol;
		yourself.
]

{ #category : #accessing }
GtGitImageWorktrees >> operationRequests [
	^ GtGitImageWorktreeOperation specifications
		collect: [ :specification | self operationRequestFor: specification first. ].
]

{ #category : #accessing }
GtGitImageWorktrees >> operationResults [
	^ self operationLock
		critical: [ (operationResults ifNil: [ operationResults := OrderedCollection new. ]) copy. ].
]

{ #category : #manifest }
GtGitImageWorktrees >> parseManifest: aString [
	| entries seen |
	entries := OrderedCollection new.
	seen := Set new.
	aString lines
		do: [ :line | 
			| fields entry |
			(line isEmpty or: [ line first = $#. ])
				ifFalse: [ fields := line splitOn: Character tab.
					((fields size between: 3 and: 4) and: [ fields second isNotEmpty. ])
						ifFalse: [ self
								error: 'Expected repository, origin, build ref and optional bootstrap alias: ' , line. ].
					self validateRepositoryPath: fields first.
					(seen includes: fields first)
						ifTrue: [ self error: 'Duplicate manifest entry: ' , fields first. ].
					seen add: fields first.
					entry := GtGitImageWorktreeManifestEntry new
							repositoryPath: fields first;
							originUrl: fields second;
							buildRef: fields third;
							bootstrapAlias: (fields size = 4 ifTrue: [ fields fourth. ] ifFalse: [ ''. ]);
							yourself.
					self validateEntry: entry.
					entries add: entry. ]. ].
	^ entries asArray.
]

{ #category : #discovery }
GtGitImageWorktrees >> parseWorktrees: bytes repository: aPath directory: aDirectory [
	| result current |
	result := OrderedCollection new.
	current := nil.
	(bytes utf8Decoded splitOn: Character null)
		do: [ :record | 
			record isEmpty
				ifTrue: [ current := nil. ]
				ifFalse: [ (record beginsWith: 'worktree ')
						ifTrue: [ current := GtGitImageRegisteredWorktree new
									manager: self;
									repositoryPath: aPath;
									centralDirectory: aDirectory;
									checkoutDirectory: (record allButFirst: 9) asFileReference;
									attributes: Dictionary new;
									yourself.
							current checkoutDirectory = aDirectory ifFalse: [ result add: current. ]. ]
						ifFalse: [ current
								ifNotNil: [ (record beginsWith: 'HEAD ')
										ifTrue: [ current head: (record allButFirst: 5). ].
									(record beginsWith: 'branch ')
										ifTrue: [ current branch: (record allButFirst: 7). ].
									current attributes
										at: (record copyUpTo: Character space)
										put: ((record includes: Character space)
												ifTrue: [ record copyAfter: Character space. ]
												ifFalse: [ ''. ]). ]. ]. ]. ].
	^ result asArray.
]

{ #category : #private }
GtGitImageWorktrees >> performEntry: entry phase: phase result: result do: aBlock [
	^ self
		performEntry: entry
		phase: phase
		result: result
		recordCompletion: true
		do: aBlock.
]

{ #category : #private }
GtGitImageWorktrees >> performEntry: entry phase: phase result: result recordCompletion: recordCompletion do: aBlock [
	^ [ | value |
	value := aBlock value.
	recordCompletion
		ifTrue: [ result
				record: entry
				phase: phase
				status: #completed
				value: value. ].
	true. ]
		on: Error
		do: [ :error | 
			result
				record: entry
				phase: phase
				status: #failed
				value: error.
			false. ].
]

{ #category : #validation }
GtGitImageWorktrees >> preflightCentralEntries: entries [
	entries
		do: [ :entry | 
			| directory |
			directory := self cacheDirectory / entry repositoryPath.
			(directory exists or: [ directory isSymlink. ])
				ifTrue: [ self validateCentralFor: entry. ]. ].
]

{ #category : #validation }
GtGitImageWorktrees >> preflightFallbackFor: entry workspace: workspace repository: repository [
	| commit branch checkout |
	commit := self commitFor: entry buildRef in: repository.
	commit
		ifNil: [ self error: 'Build ref does not resolve to a commit: ' , entry buildRef. ].
	checkout := workspace gitrepsDirectory / entry repositoryPath.
	branch := entry bootstrapBranch.
	((entry buildRef beginsWith: 'refs/tags/')
		and: [ (self commitFor: 'refs/remotes/origin/' , branch in: repository) notNil. ])
		ifTrue: [ self error: 'Build tag conflicts with an upstream branch: ' , branch. ].
	self
		checkBranch: branch
		for: checkout
		at: commit
		repository: repository
		entry: entry.
	entry bootstrapAlias
		ifNotEmpty: [ :alias | 
			(self commitFor: 'refs/remotes/origin/' , alias in: repository)
				ifNotNil: [ self error: 'Bootstrap alias conflicts with an upstream branch: ' , alias. ].
			self
				checkBranch: alias
				for: checkout
				at: commit
				repository: repository
				entry: entry. ].
	self
		validateRefNamespaces: (self fallbackRefNamesFor: entry workspace: workspace)
		in: repository.
]

{ #category : #creation }
GtGitImageWorktrees >> prepareCacheFor: entry [
	| directory staging staged repository output |
	directory := self cacheDirectory / entry repositoryPath.
	(directory exists or: [ directory isSymlink. ])
		ifTrue: [ repository := self validateCentralFor: entry.
			self
				gitRawAt: repository
				args: #('config' '--replace-all' 'remote.origin.fetch' '+refs/heads/*:refs/remotes/origin/*').
			self
				gitRawAt: repository
				args: #('fetch' '--quiet' '--prune' '--tags' 'origin').
			^ repository. ].
	directory parent ensureCreateDirectory.
	staging := (directory parent
			/ (directory basename , '.init.' , UUID new asString)) ensureCreateDirectory.
	staged := (staging / 'repo') ensureCreateDirectory.
	[ self gitRawAt: staged args: #('init' '--quiet' '--bare').
	self
		gitRawAt: staged
		args: {'remote'.
				'add'.
				'--'.
				'origin'.
				entry originUrl}.
	self
		gitRawAt: staged
		args: #('config' '--replace-all' 'remote.origin.fetch' '+refs/heads/*:refs/remotes/origin/*').
	self gitRawAt: staged args: #('fetch' '--quiet' '--prune' '--tags' 'origin').
	output := GtExternalProcessBuilder new
			command: 'mv';
			args: {'-Tn'.
					'--'.
					staged fullName.
					directory fullName};
			output.
	output status isSuccess
		ifFalse: [ self error: 'Cannot publish fetched cache: ' , directory fullName. ].
	repository := self validateCentralFor: entry. ]
		ensure: [ staging exists ifTrue: [ staging deleteAll. ]. ].
	^ repository.
]

{ #category : #creation }
GtGitImageWorktrees >> prepareWorktreeFor: entry workspace: workspace force: force [
	| repository checkout commit branch previous aliasPrevious |
	repository := self validateCentralFor: entry.
	commit := self commitFor: entry buildRef in: repository.
	commit
		ifNil: [ self error: 'Build ref does not resolve to a commit: ' , entry buildRef. ].
	checkout := workspace gitrepsDirectory / entry repositoryPath.
	(checkout exists or: [ checkout isSymlink. ])
		ifTrue: [ ((self checkoutAt: checkout belongsTo: repository)
				and: [ (self commitFor: 'HEAD' in: checkout) = commit. ])
				ifFalse: [ self
						error: 'Worktree already exists at a different commit or repository: '
								, checkout fullName. ]. ].
	branch := entry bootstrapBranch.
	((entry buildRef beginsWith: 'refs/tags/')
		and: [ (self commitFor: 'refs/remotes/origin/' , branch in: repository) notNil. ])
		ifTrue: [ self error: 'Build tag conflicts with an upstream branch: ' , branch. ].
	previous := self
			checkBranch: branch
			for: checkout
			at: commit
			repository: repository
			entry: entry.
	entry bootstrapAlias
		ifNotEmpty: [ :alias | 
			(self commitFor: 'refs/remotes/origin/' , alias in: repository)
				ifNotNil: [ self error: 'Bootstrap alias conflicts with an upstream branch: ' , alias. ].
			aliasPrevious := self
					checkBranch: alias
					for: checkout
					at: commit
					repository: repository
					entry: entry. ].
	checkout exists
		ifTrue: [ (self hasDisallowedChangesAt: checkout)
				ifTrue: [ force
						ifFalse: [ self error: 'Worktree already exists with changes: ' , checkout fullName. ].
					self gitRawAt: checkout args: #('reset' '--hard' '--quiet' 'HEAD').
					self gitRawAt: checkout args: #('clean' '-fd' '--quiet'). ]. ].
	self
		updateBranch: branch
		to: commit
		previous: previous
		in: repository.
	entry bootstrapAlias
		ifNotEmpty: [ :alias | 
			alias = branch
				ifFalse: [ self
						updateBranch: alias
						to: commit
						previous: aliasPrevious
						in: repository. ]. ].
	(checkout / '.git') exists
		ifFalse: [ checkout parent ensureCreateDirectory.
			self
				gitRawAt: repository
				args: {'worktree'.
						'add'.
						'--quiet'.
						'--force'.
						'--detach'.
						checkout fullName.
						commit}. ].
	self
		gitRawAt: checkout
		args: {'symbolic-ref'.
				'HEAD'.
				'refs/heads/' , branch}.
	^ GtGitImageRegisteredWorktree new
		repositoryPath: entry repositoryPath;
		centralDirectory: repository;
		checkoutDirectory: checkout;
		head: commit;
		branch: 'refs/heads/' , branch;
		attributes: Dictionary new;
		yourself.
]

{ #category : #private }
GtGitImageWorktrees >> publishManifestContents: contents to: output [
	| staging staged published |
	output parent ensureCreateDirectory.
	staging := output parent
			/ ('.' , output basename , '.generate.' , UUID new asString).
	staging createDirectory.
	staged := staging / 'manifest.tsv'.
	[ staged writeStreamDo: [ :stream | stream nextPutAll: contents. ].
	published := GtExternalProcessBuilder new
			command: 'mv';
			args: {'-Tf'.
					'--'.
					staged fullName.
					output fullName};
			output.
	published status isSuccess
		ifFalse: [ self error: 'Cannot publish generated manifest: ' , output fullName. ]. ]
		ensure: [ staging exists ifTrue: [ staging deleteAll. ]. ].
	^ output.
]

{ #category : #'pull operations' }
GtGitImageWorktrees >> pullIntegrationRefFor: aRegistration [
	| entry model fallback |
	entry := self manifestEntries
			detect: [ :each | each repositoryPath = aRegistration repositoryPath. ]
			ifNone: [ self
					error: 'Repository missing from manifest: ' , aRegistration repositoryPath. ].
	self validateCentralFor: entry.
	model := GtGitRepository
			fromIcebergRepository: (IceGitCliRepository on: aRegistration checkoutDirectory).
	fallback := (entry buildRef beginsWith: 'refs/remotes/origin/')
			ifTrue: [ entry buildRef. ]
			ifFalse: [ nil. ].
	^ model
		pullIntegrationRefForImageBranch: 'gt-images/'
				, aRegistration workspaceDirectory parent basename
		fallback: fallback
		ifUnavailable: [ :message | self error: message. ].
]

{ #category : #operations }
GtGitImageWorktrees >> pullOriginFor: repositoryPath in: imagePath [
	^ self
		pullOriginFor: repositoryPath
		in: imagePath
		manifest: self configuredManifest.
]

{ #category : #operations }
GtGitImageWorktrees >> pullOriginFor: repositoryPath in: imagePath manifest: manifestPath [
	^ self
		integrateOriginFor: repositoryPath
		in: imagePath
		manifest: manifestPath
		pushing: false.
]

{ #category : #'pull operations' }
GtGitImageWorktrees >> pullOriginFor: repositoryPath in: imagePath manifest: manifestPath expectedDestination: destination [
	^ self
		integrateOriginFor: repositoryPath
		in: imagePath
		manifest: manifestPath
		pushing: false
		expectedDestination: destination.
]

{ #category : #'integration operations' }
GtGitImageWorktrees >> pushIntegrationRefFor: aRegistration [
	^ self pullIntegrationRefFor: aRegistration.
]

{ #category : #operations }
GtGitImageWorktrees >> pushOriginFor: repositoryPath in: imagePath [
	^ self
		pushOriginFor: repositoryPath
		in: imagePath
		manifest: self configuredManifest.
]

{ #category : #operations }
GtGitImageWorktrees >> pushOriginFor: repositoryPath in: imagePath manifest: manifestPath [
	^ self
		integrateOriginFor: repositoryPath
		in: imagePath
		manifest: manifestPath
		pushing: true.
]

{ #category : #'integration operations' }
GtGitImageWorktrees >> pushOriginFor: repositoryPath in: imagePath manifest: manifestPath expectedDestination: destination [
	^ self
		integrateOriginFor: repositoryPath
		in: imagePath
		manifest: manifestPath
		pushing: true
		expectedDestination: destination.
]

{ #category : #private }
GtGitImageWorktrees >> recordIntegrationFor: entry imageBranch: branch repository: repository [
	| key |
	key := 'branch.' , branch , '.gtIntegrationRef'.
	(entry buildRef beginsWith: 'refs/remotes/origin/')
		ifTrue: [ self
				gitRawAt: repository
				args: {'config'.
						'--local'.
						'--replace-all'.
						key.
						entry buildRef}. ]
		ifFalse: [ [ self
				gitRawAt: repository
				args: {'config'.
						'--local'.
						'--unset-all'.
						key}. ]
				on: GtGitCliCommandError
				do: [ :error | error exitCode = 5 ifFalse: [ error pass. ]. ]. ].
]

{ #category : #operations }
GtGitImageWorktrees >> recreate: repositoryPath in: imagePath [
	^ self
		recreate: repositoryPath
		in: imagePath
		manifest: self configuredManifest
		force: false.
]

{ #category : #operations }
GtGitImageWorktrees >> recreate: repositoryPath in: imagePath force: force [
	^ self
		recreate: repositoryPath
		in: imagePath
		manifest: self configuredManifest
		force: force.
]

{ #category : #operations }
GtGitImageWorktrees >> recreate: repositoryPath in: imagePath manifest: manifestPath force: force [
	^ self
		runOperation: #recreate
		in: imagePath
		manifest: manifestPath
		creating: false
		centralEntries: [ :entries | 
			self validateRepositoryPath: repositoryPath.
			{entries
					detect: [ :each | each repositoryPath = repositoryPath. ]
					ifNone: [ self error: 'Repository missing from manifest: ' , repositoryPath. ]}. ]
		do: [ :entries :workspace :result | 
			| entry |
			entry := entries detect: [ :each | each repositoryPath = repositoryPath. ].
			self
				recreateEntry: entry
				workspace: workspace
				force: force
				result: result. ].
]

{ #category : #recreation }
GtGitImageWorktrees >> recreateEntry: entry workspace: workspace force: force result: result [
	| directory checkout registrations tip canContinue |
	directory := self
			normalizedDirectory: self cacheDirectory / entry repositoryPath.
	checkout := workspace gitrepsDirectory / entry repositoryPath.
	registrations := directory isDirectory
			ifTrue: [ (self registrationsForSelection: entry repositoryPath -> directory)
					select: [ :each | 
						(self normalizedDirectory: each checkoutDirectory)
							= (self normalizedDirectory: checkout). ]. ]
			ifFalse: [ #(). ].
	(checkout exists or: [ checkout isSymlink. ])
		ifTrue: [ registrations isEmpty
				ifTrue: [ self error: 'No linked registration for: ' , checkout fullName. ]. ].
	registrations
		do: [ :each | 
			self
				validateRemovalOf: each
				force: force
				allowMissing: true. ].
	tip := directory isDirectory
			ifTrue: [ self commitFor: 'refs/heads/' , workspace imageBranch in: directory. ]
			ifFalse: [ nil. ].
	tip
		ifNotNil: [ ((self worktreesAt: directory entry: entry)
				anySatisfy: [ :each | 
					each branch = ('refs/heads/' , workspace imageBranch)
						and: [ (self normalizedDirectory: each checkoutDirectory)
								~= (self normalizedDirectory: checkout). ]. ])
				ifTrue: [ self error: 'Image branch is checked out elsewhere: ' , workspace imageBranch. ]. ]
		ifNil: [ canContinue := self
					performEntry: entry
					phase: #cache
					result: result
					do: [ directory := self prepareCacheFor: entry. ].
			canContinue
				ifFalse: [ result
						record: entry
						phase: #recreate
						status: #skipped
						value: 'Cache preparation failed'.
					^ self. ].
			self
				preflightFallbackFor: entry
				workspace: workspace
				repository: directory. ].
	canContinue := true.
	(self uniqueRegistrations: registrations)
		do: [ :each | 
			(self
				removeRegistration: each
				force: force
				result: result
				cleanupCheckout: checkout) ifFalse: [ canContinue := false. ]. ].
	canContinue
		ifTrue: [ tip
				ifNotNil: [ canContinue := self
							performEntry: entry
							phase: #recreate
							result: result
							do: [ checkout parent ensureCreateDirectory.
								self
									gitRawAt: directory
									args: {'worktree'.
											'add'.
											'--'.
											checkout fullName.
											workspace imageBranch}.
								tip. ]. ]
				ifNil: [ canContinue := self
							performEntry: entry
							phase: #recreate
							result: result
							do: [ self
									prepareWorktreeFor: entry
									workspace: workspace
									force: force. ]. ].
			canContinue
				ifTrue: [ self
						transitionEntry: entry
						workspace: workspace
						result: result
						release: false. ]. ]
		ifFalse: [ result
				record: entry
				phase: #recreate
				status: #skipped
				value: 'Worktree removal failed'. ].
]

{ #category : #private }
GtGitImageWorktrees >> refreshWorkspace: workspace result: result [
	[ workspace
		worktrees: (self registrations
				select: [ :each | 
					each workspaceDirectory notNil
						and: [ (self normalizedDirectory: each workspaceDirectory)
								= (self normalizedDirectory: workspace gitrepsDirectory). ]. ]). ]
		on: Error
		do: [ :error | 
			result
				record: nil
				phase: #refresh
				status: #failed
				value: error. ].
]

{ #category : #discovery }
GtGitImageWorktrees >> registeredWorktrees [
	^ self uniqueCheckouts: self registrations.
]

{ #category : #queries }
GtGitImageWorktrees >> registeredWorktreesMatching: aPattern [
	^ self
		filter: self registeredWorktrees
		matching: aPattern
		by: [ :each | each checkoutDirectory fullName. ].
]

{ #category : #discovery }
GtGitImageWorktrees >> registrations [
	| result |
	self cacheDirectory isDirectory
		ifFalse: [ self
				error: 'Central repository directory does not exist: ' , self cacheDirectory fullName. ].
	result := OrderedCollection new.
	self cacheDirectory directories
		do: [ :owner | 
			owner directories
				do: [ :directory | 
					| path repository executor raw normalized |
					path := owner basename , '/' , directory basename.
					self validateRepositoryPath: path.
					normalized := self normalizedDirectory: directory.
					repository := IceGitCliRepository on: normalized.
					(repository runGitWithArgs: #('rev-parse' '--is-bare-repository')) first
						= 'true'
						ifFalse: [ self error: 'Not a bare Git repository: ' , directory fullName. ].
					executor := IceGitCliPlatform current executor.
					executor repository: repository.
					raw := executor
							runGitRawWithArgs: #('worktree' 'list' '--porcelain' '-z')
							for: #registrations.
					result
						addAll: (self
								parseWorktrees: raw
								repository: path
								directory: normalized). ]. ].
	^ (result
		sorted: [ :a :b | 
			a checkoutDirectory = b checkoutDirectory
				ifTrue: [ a repositoryPath < b repositoryPath. ]
				ifFalse: [ a checkoutDirectory fullName < b checkoutDirectory fullName. ]. ])
		asArray.
]

{ #category : #private }
GtGitImageWorktrees >> registrationsForSelection: selection [
	^ self
		parseWorktrees: (self
				gitRawAt: selection value
				args: #('worktree' 'list' '--porcelain' '-z'))
		repository: selection key
		directory: selection value.
]

{ #category : #operations }
GtGitImageWorktrees >> releaseBootstrapIn: imagePath [
	^ self releaseBootstrapIn: imagePath manifest: self configuredManifest.
]

{ #category : #operations }
GtGitImageWorktrees >> releaseBootstrapIn: imagePath manifest: manifestPath [
	^ self
		runOperation: #releaseBootstrap
		in: imagePath
		manifest: manifestPath
		creating: false
		do: [ :entries :workspace :result | 
			self
				transitionEntries: entries
				workspace: workspace
				result: result
				release: true. ].
]

{ #category : #operations }
GtGitImageWorktrees >> rememberOperationResult: aResult [
	| otherManagers |
	otherManagers := IdentitySet new.
	aResult allWorkspaces
		do: [ :workspace | 
			(workspace manager isNil
				or: [ workspace manager cacheDirectoryPath = self cacheDirectoryPath
						and: [ workspace manager defaultManifestPath = self defaultManifestPath. ]. ])
				ifTrue: [ workspace manager: self.
					workspace worktrees do: [ :registration | registration manager: self. ]. ]
				ifFalse: [ otherManagers add: workspace manager. ]. ].
	otherManagers do: [ :each | each retainOperationResult: aResult. ].
	self retainOperationResult: aResult.
]

{ #category : #private }
GtGitImageWorktrees >> rememberWorkspacesFor: registrations result: result [
	registrations
		do: [ :each | 
			each workspaceDirectory
				ifNotNil: [ :directory | 
					result
						addWorkspace: (GtGitImageWorkspace new
								manager: self;
								directory: directory parent;
								worktrees: #();
								yourself). ]. ].
]

{ #category : #operations }
GtGitImageWorktrees >> removeBranch: branch [
	^ self
		removeBranch: branch
		repositories: #()
		force: false
		deleteBranches: false.
]

{ #category : #operations }
GtGitImageWorktrees >> removeBranch: branch repositories: repositories [
	^ self
		removeBranch: branch
		repositories: repositories
		force: false
		deleteBranches: false.
]

{ #category : #operations }
GtGitImageWorktrees >> removeBranch: branch repositories: requested force: force deleteBranches: deleteBranches [
	^ self
		runRemoval: #removeBranch
		do: [ :result | 
			| selections registrations branches |
			self validateRemovalBranch: branch.
			selections := self repositorySelections: requested.
			registrations := self
					uniqueRegistrations: (selections
							flatCollect: [ :selection | 
								(self registrationsForSelection: selection)
									select: [ :each | each branch = ('refs/heads/' , branch). ]. ]).
			self rememberWorkspacesFor: registrations result: result.
			registrations
				do: [ :each | 
					self
						validateRemovalOf: each
						force: force
						allowMissing: true. ].
			branches := deleteBranches
					ifTrue: [ selections
							select: [ :each | (self commitFor: 'refs/heads/' , branch in: each value) notNil. ]. ]
					ifFalse: [ #(). ].
			(registrations isEmpty and: [ branches isEmpty. ])
				ifTrue: [ self error: 'No matching worktrees or branches found: ' , branch. ].
			self
				removeRegistrations: registrations
				branch: branch
				selections: selections
				force: force
				deleteBranches: deleteBranches
				result: result. ].
]

{ #category : #cleanup }
GtGitImageWorktrees >> removeEmptyDirectory: directory [
	(directory isSymlink not
		and: [ directory isDirectory and: [ directory children isEmpty. ]. ])
		ifTrue: [ directory delete. ].
]

{ #category : #operations }
GtGitImageWorktrees >> removeFrom: imagePath [
	^ self
		removeFrom: imagePath
		repositories: #()
		force: false
		deleteBranches: false.
]

{ #category : #operations }
GtGitImageWorktrees >> removeFrom: imagePath repositories: repositories [
	^ self
		removeFrom: imagePath
		repositories: repositories
		force: false
		deleteBranches: false.
]

{ #category : #operations }
GtGitImageWorktrees >> removeFrom: imagePath repositories: requested force: force deleteBranches: deleteBranches [
	^ self
		runRemoval: #remove
		do: [ :result | 
			| workspace paths registrations selections |
			workspace := self workspaceIn: imagePath.
			result workspace: workspace.
			paths := self imageRepositoryPathsIn: workspace requested: requested.
			registrations := self imageRegistrationsIn: workspace paths: paths.
			selections := paths
					collect: [ :path | path -> (self bareDirectoryForPath: path). ].
			registrations
				do: [ :each | 
					self
						validateRemovalOf: each
						force: force
						allowMissing: false. ].
			self
				removeRegistrations: registrations
				branch: workspace imageBranch
				selections: selections
				force: force
				deleteBranches: deleteBranches
				result: result
				cleanupRoot: workspace gitrepsDirectory.
			self removeEmptyDirectory: workspace gitrepsDirectory. ].
]

{ #category : #removal }
GtGitImageWorktrees >> removeRegistration: registration force: force result: result [
	^ self
		removeRegistration: registration
		force: force
		result: result
		cleanupCheckout: registration checkoutDirectory.
]

{ #category : #removal }
GtGitImageWorktrees >> removeRegistration: registration force: force result: result cleanupCheckout: cleanupCheckout [
	^ self
		performEntry: registration
		phase: #remove
		result: result
		do: [ self
				gitRawAt: registration centralDirectory
				args: (force
						ifTrue: [ {'worktree'.
								'remove'.
								'--force'.
								'--'.
								registration checkoutDirectory fullName}. ]
						ifFalse: [ {'worktree'.
								'remove'.
								'--'.
								registration checkoutDirectory fullName}. ]).
			self
				cleanupCheckoutParents: cleanupCheckout
				repositoryPath: registration repositoryPath.
			registration. ].
]

{ #category : #removal }
GtGitImageWorktrees >> removeRegistrations: registrations branch: branch selections: selections force: force deleteBranches: deleteBranches result: result [
	^ self
		removeRegistrations: registrations
		branch: branch
		selections: selections
		force: force
		deleteBranches: deleteBranches
		result: result
		cleanupRoot: nil.
]

{ #category : #removal }
GtGitImageWorktrees >> removeRegistrations: registrations branch: branch selections: selections force: force deleteBranches: deleteBranches result: result cleanupRoot: cleanupRoot [
	| failedRepositories |
	failedRepositories := Set new.
	registrations
		do: [ :registration | 
			(self
				removeRegistration: registration
				force: force
				result: result
				cleanupCheckout: (cleanupRoot
						ifNil: [ registration checkoutDirectory. ]
						ifNotNil: [ cleanupRoot / registration repositoryPath. ]))
				ifFalse: [ failedRepositories add: registration centralDirectory. ]. ].
	deleteBranches
		ifTrue: [ selections
				do: [ :selection | 
					(failedRepositories includes: selection value)
						ifTrue: [ result
								recordRepositoryPath: selection key
								phase: #deleteBranch
								status: #skipped
								value: 'Worktree removal failed'. ]
						ifFalse: [ [ (self commitFor: 'refs/heads/' , branch in: selection value)
								ifNotNil: [ self
										gitRawAt: selection value
										args: {'branch'.
												'-D'.
												'--'.
												branch}.
									result
										recordRepositoryPath: selection key
										phase: #deleteBranch
										status: #completed
										value: branch. ]
								ifNil: [ result
										recordRepositoryPath: selection key
										phase: #deleteBranch
										status: #skipped
										value: 'Branch does not exist'. ]. ]
								on: Error
								do: [ :error | 
									result
										recordRepositoryPath: selection key
										phase: #deleteBranch
										status: #failed
										value: error. ]. ]. ]. ].
]

{ #category : #queries }
GtGitImageWorktrees >> repositoriesIn: aPath [
	^ self repositoriesIn: aPath matching: ''.
]

{ #category : #queries }
GtGitImageWorktrees >> repositoriesIn: aPath matching: aPattern [
	| workspace root entries |
	workspace := self workspaceIn: aPath.
	root := self normalizedDirectory: workspace gitrepsDirectory.
	entries := self registrations
			select: [ :each | 
				each workspaceDirectory notNil
					and: [ (self normalizedDirectory: each checkoutDirectory)
							= (self normalizedDirectory: root / each repositoryPath)
							and: [ each isOwnedCheckout. ]. ]. ].
	^ self
		filter: (self uniqueCheckouts: entries)
		matching: aPattern
		by: #repositoryPath.
]

{ #category : #selection }
GtGitImageWorktrees >> repositorySelections: requested [
	| paths selections seen |
	paths := OrderedCollection new.
	(requested isNil or: [ requested isEmpty. ])
		ifTrue: [ self cacheDirectory directories
				do: [ :owner | 
					owner directories
						do: [ :directory | paths add: owner basename , '/' , directory basename. ]. ]. ]
		ifFalse: [ requested isString
				ifTrue: [ self error: 'Repository selection must be a collection of owner/repo paths'. ].
			paths addAll: requested. ].
	selections := OrderedCollection new.
	seen := Set new.
	paths asSet asArray sorted
		do: [ :path | 
			| directory |
			self validateRepositoryPath: path.
			directory := self bareDirectoryForPath: path.
			(seen includes: directory)
				ifFalse: [ seen add: directory.
					selections add: path -> directory. ]. ].
	^ selections asArray.
]

{ #category : #private }
GtGitImageWorktrees >> resetOperationState [
	lockOwner := nil.
	lockDescriptor := nil.
	lockedCache := nil.
	operationResults := nil.
	operationAnnouncer := nil.
	operationLock := nil.
]

{ #category : #operations }
GtGitImageWorktrees >> retainOperationResult: aResult [
	self operationLock
		critical: [ (operationResults ifNil: [ operationResults := OrderedCollection new. ])
				addFirst: aResult. ].
	self announceChanged.
]

{ #category : #private }
GtGitImageWorktrees >> runOperation: aSymbol in: imagePath manifest: manifestPath creating: createDirectory centralEntries: selectionBlock do: aBlock [
	| result entries workspace |
	result := GtGitImageWorktreeOperationResult new
			operation: aSymbol;
			yourself.
	[ entries := self manifestEntriesFrom: manifestPath.
	createDirectory ifTrue: [ imagePath asFileReference ensureCreateDirectory. ].
	workspace := self workspaceIn: imagePath.
	result workspace: workspace.
	self
		withCacheLockDo: [ [ self preflightCentralEntries: (selectionBlock value: entries).
			aBlock
				value: entries
				value: workspace
				value: result. ]
				on: Error
				do: [ :error | 
					result
						record: nil
						phase: #preflight
						status: #failed
						value: error. ].
			self refreshWorkspace: workspace result: result. ]. ]
		on: Error
		do: [ :error | 
			result
				record: nil
				phase: #preflight
				status: #failed
				value: error. ].
	^ result.
]

{ #category : #private }
GtGitImageWorktrees >> runOperation: aSymbol in: imagePath manifest: manifestPath creating: createDirectory do: aBlock [
	^ self
		runOperation: aSymbol
		in: imagePath
		manifest: manifestPath
		creating: createDirectory
		centralEntries: [ :entries | entries. ]
		do: aBlock.
]

{ #category : #private }
GtGitImageWorktrees >> runRemoval: operation do: aBlock [
	| result |
	result := GtGitImageWorktreeOperationResult new
			operation: operation;
			yourself.
	[ self cacheDirectory isDirectory
		ifFalse: [ self
				error: 'Central repository directory does not exist: ' , self cacheDirectory fullName. ].
	self
		withCacheLockDo: [ [ aBlock value: result. ]
				on: Error
				do: [ :error | 
					result
						record: nil
						phase: #preflight
						status: #failed
						value: error. ].
			result workspaces do: [ :each | self refreshWorkspace: each result: result. ]. ]. ]
		on: Error
		do: [ :error | 
			result
				record: nil
				phase: #preflight
				status: #failed
				value: error. ].
	^ result.
]

{ #category : #paths }
GtGitImageWorktrees >> symbolicLinkTarget: aReference [
	| output target |
	output := GtExternalProcessBuilder new
			command: 'readlink';
			args: {'--zero'.
					'--'.
					aReference fullName};
			output.
	output status isSuccess
		ifFalse: [ self error: 'Cannot read symbolic link: ' , aReference fullName. ].
	target := output stdoutBytes utf8Decoded.
	(target isNotEmpty and: [ target last = Character null. ])
		ifFalse: [ self error: 'Invalid readlink output'. ].
	target := Path from: target allButLast.
	^ target isRelative
		ifTrue: [ aReference parent resolvePath: target. ]
		ifFalse: [ target asFileReference. ].
]

{ #category : #private }
GtGitImageWorktrees >> transitionEntries: entries workspace: workspace result: result release: release [
	entries
		do: [ :entry | 
			self
				transitionEntry: entry
				workspace: workspace
				result: result
				release: release. ].
]

{ #category : #private }
GtGitImageWorktrees >> transitionEntry: entry workspace: workspace result: result release: release [
	| phase repository checkout current imageRef commit previous |
	phase := release ifTrue: [ #releaseBootstrap. ] ifFalse: [ #attach. ].
	[ repository := self
			normalizedDirectory: self cacheDirectory / entry repositoryPath.
	checkout := workspace gitrepsDirectory / entry repositoryPath.
	(self checkoutAt: checkout belongsTo: repository)
		ifFalse: [ result
				record: entry
				phase: phase
				status: #skipped
				value: 'Missing or foreign checkout'.
			^ self. ].
	imageRef := 'refs/heads/' , workspace imageBranch.
	current := [ self gitTextAt: checkout args: #('symbolic-ref' '--quiet' 'HEAD'). ]
			on: GtGitCliCommandError
			do: [ :error | error exitCode = 1 ifTrue: [ ''. ] ifFalse: [ error pass. ]. ].
	current = imageRef
		ifTrue: [ release
				ifFalse: [ self
						recordIntegrationFor: entry
						imageBranch: workspace imageBranch
						repository: repository.
					result
						record: entry
						phase: #integrationRef
						status: #completed
						value: entry buildRef. ].
			result
				record: entry
				phase: phase
				status: #skipped
				value: 'Already on image branch'.
			^ self. ].
	(current isNotEmpty
		and: [ current ~= ('refs/heads/' , entry bootstrapBranch)
				and: [ entry bootstrapAlias isEmpty
						or: [ current ~= ('refs/heads/' , entry bootstrapAlias). ]. ]. ])
		ifTrue: [ result
				record: entry
				phase: phase
				status: #skipped
				value: 'Unrelated branch: ' , current.
			^ self. ].
	commit := self commitFor: 'HEAD' in: checkout.
	commit ifNil: [ self error: 'Checkout HEAD does not resolve to a commit'. ].
	release
		ifTrue: [ current isEmpty
				ifTrue: [ result
						record: entry
						phase: phase
						status: #skipped
						value: 'Already detached'.
					^ self. ].
			self
				gitRawAt: checkout
				args: {'update-ref'.
						'--no-deref'.
						'-m'.
						'Release GT bootstrap branch'.
						'HEAD'.
						commit}. ]
		ifFalse: [ ((self worktreesAt: repository entry: entry)
				anySatisfy: [ :each | each branch = imageRef. ])
				ifTrue: [ self error: 'Image branch is checked out elsewhere: ' , workspace imageBranch. ].
			previous := self commitFor: imageRef in: repository.
			previous
				ifNotNil: [ previous = commit
						ifFalse: [ self
								error: 'Image branch points to a different commit: ' , workspace imageBranch. ]. ].
			previous
				ifNil: [ self
						updateBranch: workspace imageBranch
						to: commit
						previous: nil
						in: repository.
					result
						record: entry
						phase: #imageBranch
						status: #completed
						value: commit. ].
			self
				recordIntegrationFor: entry
				imageBranch: workspace imageBranch
				repository: repository.
			result
				record: entry
				phase: #integrationRef
				status: #completed
				value: entry buildRef.
			self
				gitRawAt: checkout
				args: {'symbolic-ref'.
						'-m'.
						'Attach GT image branch'.
						'HEAD'.
						imageRef}. ].
	result
		record: entry
		phase: phase
		status: #completed
		value: commit. ]
		on: Error
		do: [ :error | 
			result
				record: entry
				phase: phase
				status: #failed
				value: error. ].
]

{ #category : #private }
GtGitImageWorktrees >> uniqueCheckouts: aCollection [
	| seen |
	seen := Set new.
	^ aCollection
		select: [ :each | 
			| key |
			key := each checkoutDirectory fullName.
			(seen includes: key)
				ifTrue: [ false. ]
				ifFalse: [ seen add: key.
					true. ]. ].
]

{ #category : #private }
GtGitImageWorktrees >> uniqueRegistrations: registrations [
	| seen |
	seen := Set new.
	^ registrations
		select: [ :each | 
			| key |
			key := {each centralDirectory.
					each checkoutDirectory}.
			(seen includes: key)
				ifTrue: [ false. ]
				ifFalse: [ seen add: key.
					true. ]. ].
]

{ #category : #private }
GtGitImageWorktrees >> updateBranch: branch to: commit previous: previous in: repository [
	previous = commit ifTrue: [ ^ self. ].
	self
		gitRawAt: repository
		args: {'update-ref'.
				'refs/heads/' , branch.
				commit.
				previous ifNil: [ ''. ]}.
]

{ #category : #validation }
GtGitImageWorktrees >> validateCentralFor: anEntry [
	| directory origin |
	directory := self
			normalizedDirectory: self cacheDirectory / anEntry repositoryPath.
	(self gitTextAt: directory args: #('rev-parse' '--is-bare-repository'))
		= 'true'
		ifFalse: [ self error: 'Not a bare Git repository: ' , directory fullName. ].
	origin := self
			gitTextAt: directory
			args: #('config' '--get' 'remote.origin.url').
	origin = anEntry originUrl
		ifFalse: [ self error: 'Unexpected origin for: ' , anEntry repositoryPath. ].
	^ directory.
]

{ #category : #validation }
GtGitImageWorktrees >> validateEntry: anEntry [
	| ref alias |
	self validateRepositoryPath: anEntry repositoryPath.
	{anEntry repositoryPath.
		anEntry originUrl.
		anEntry buildRef.
		anEntry bootstrapAlias} do: [ :field | self validateManifestField: field. ].
	anEntry originUrl ifEmpty: [ self error: 'Manifest origin cannot be empty'. ].
	ref := anEntry buildRef.
	alias := anEntry bootstrapAlias.
	(((ref beginsWith: 'refs/remotes/origin/')
		or: [ ref beginsWith: 'refs/tags/'. ])
		and: [ self git isValidFullRefName: ref. ])
		ifFalse: [ self error: 'Invalid build ref: ' , ref. ].
	((ref beginsWith: 'refs/remotes/origin/gt-images/')
		or: [ (ref beginsWith: 'refs/tags/gt-images/')
				or: [ alias beginsWith: 'gt-images/'. ]. ])
		ifTrue: [ self error: 'Image branches are reserved for image worktrees'. ].
	(alias isNotEmpty
		and: [ (self git isValidFullRefName: 'refs/heads/' , alias) not. ])
		ifTrue: [ self error: 'Invalid bootstrap alias: ' , alias. ].
]

{ #category : #private }
GtGitImageWorktrees >> validateManifestField: aString [
	(aString
		anySatisfy: [ :character | 
			{Character tab.
				Character cr.
				Character lf.
				Character null} includes: character. ])
		ifTrue: [ self error: 'Manifest fields cannot contain tabs, newlines or NUL characters'. ].
]

{ #category : #private }
GtGitImageWorktrees >> validateManifestOutput: output checkouts: checkouts [
	checkouts
		do: [ :association | 
			| checkout marker directories |
			checkout := self normalizedDirectory: association value.
			marker := checkout / '.git'.
			output = marker
				ifTrue: [ self error: 'Manifest output would replace Git metadata: ' , output fullName. ].
			directories := {self
						gitTextAt: checkout
						args: #('rev-parse' '--absolute-git-dir').
					self
						gitTextAt: checkout
						args: #('rev-parse' '--path-format=absolute' '--git-common-dir')}.
			directories
				do: [ :path | 
					| directory |
					directory := self normalizedDirectory: path.
					(output = directory or: [ directory contains: output. ])
						ifTrue: [ self error: 'Manifest output is inside Git metadata: ' , output fullName. ]. ]. ].
]

{ #category : #'pull operations' }
GtGitImageWorktrees >> validatePullRegistration: aRegistration [
	^ self
		validatePullRegistration: aRegistration
		registrations: self registrations.
]

{ #category : #'pull operations' }
GtGitImageWorktrees >> validatePullRegistration: aRegistration registrations: registrations [
	| matches current reason |
	matches := registrations
			select: [ :each | 
				(self normalizedDirectory: each checkoutDirectory)
					= (self normalizedDirectory: aRegistration checkoutDirectory). ].
	matches size = 1
		ifFalse: [ self
				error: 'Checkout registration is missing or ambiguous; resolve registrations before pulling.'. ].
	current := matches first.
	(current repositoryPath = aRegistration repositoryPath
		and: [ current centralDirectory = aRegistration centralDirectory
				and: [ current branch = aRegistration branch
						and: [ current head = aRegistration head. ]. ]. ])
		ifFalse: [ self error: 'Checkout registration changed; reopen the pull request.'. ].
	reason := current operationUnavailableReasonFor: #pullOrigin.
	reason ifNotNil: [ self error: reason. ].
	^ current.
]

{ #category : #validation }
GtGitImageWorktrees >> validateRefNamespaces: plannedRefs in: repository [
	| planned existing candidates |
	planned := plannedRefs asSet asArray sorted.
	existing := (self
			gitTextAt: repository
			args: #('for-each-ref' '--format=%(refname)')) lines.
	candidates := (existing , planned) asSet asArray sorted.
	planned
		do: [ :ref | 
			candidates
				do: [ :other | 
					(ref ~= other
						and: [ (ref beginsWith: other , '/') or: [ other beginsWith: ref , '/'. ]. ])
						ifTrue: [ self error: 'Git ref namespace conflict: ' , ref , ' and ' , other. ]. ]. ].
]

{ #category : #validation }
GtGitImageWorktrees >> validateRemovalBranch: branch [
	((branch isEmpty or: [ branch first = $-. ])
		or: [ (self git isValidFullRefName: 'refs/heads/' , branch) not. ])
		ifTrue: [ self error: 'Invalid branch name: ' , branch. ].
]

{ #category : #validation }
GtGitImageWorktrees >> validateRemovalOf: registration force: force allowMissing: allowMissing [
	| checkout |
	checkout := registration checkoutDirectory.
	(self normalizedDirectory: checkout) = registration centralDirectory
		ifTrue: [ self error: 'Cannot remove the central repository worktree'. ].
	(checkout exists or: [ checkout isSymlink. ])
		ifFalse: [ allowMissing ifTrue: [ ^ self. ].
			self error: 'Linked worktree does not exist: ' , checkout fullName. ].
	registration isOwnedCheckout
		ifFalse: [ self error: 'Worktree belongs to another repository: ' , checkout fullName. ].
	(force not
		and: [ (self gitRawAt: checkout args: #('status' '--porcelain' '-z')) isNotEmpty. ])
		ifTrue: [ self error: 'Worktree has changes: ' , checkout fullName. ].
]

{ #category : #validation }
GtGitImageWorktrees >> validateRepositoryPath: aString [
	((aString matchesRegex: '[A-Za-z0-9._-]+/[A-Za-z0-9._-]+')
		and: [ (aString splitOn: $/) noneSatisfy: [ :each | #('.' '..') includes: each. ]. ])
		ifFalse: [ self error: 'Invalid repository path: ' , aString. ].
]

{ #category : #locking }
GtGitImageWorktrees >> withCacheLockDo: aBlock [
	| descriptor library directory |
	lockOwner == Processor activeProcess
		ifTrue: [ (lockedCache = self cacheDirectory and: [ lockDescriptor notNil. ])
				ifFalse: [ self error: 'Invalid cache lock scope'. ].
			^ aBlock value. ].
	directory := self cacheDirectory.
	directory ensureCreateDirectory.
	library := GtGitImageWorktreeLibC uniqueInstance.
	descriptor := library
			open: (directory / '.build.lock') fullName
			flags: 524354
			mode: 384.
	descriptor < 0
		ifTrue: [ self
				error: 'Cannot open cache lock (errno ' , library errorNumber asString , ')'. ].
	^ [ self acquireCacheLock: descriptor using: library.
	self cacheDirectory = directory
		ifFalse: [ self error: 'Cache directory changed while waiting for its lock'. ].
	lockOwner := Processor activeProcess.
	lockDescriptor := descriptor.
	lockedCache := directory.
	aBlock value. ]
		ensure: [ lockDescriptor = descriptor
				ifTrue: [ lockOwner := nil.
					lockDescriptor := nil.
					lockedCache := nil. ].
			library close: descriptor. ].
]

{ #category : #queries }
GtGitImageWorktrees >> workspaceDirectoriesMatching: aPattern [
	| directories |
	directories := ((self registeredWorktrees collect: #workspaceDirectory)
			reject: #isNil) asSet asArray sorted: [ :a :b | a fullName < b fullName. ].
	^ self
		filter: directories
		matching: aPattern
		by: #fullName.
]

{ #category : #paths }
GtGitImageWorktrees >> workspaceIn: aPath [
	| directory iceberg expected |
	directory := self normalizedDirectory: aPath.
	directory isDirectory
		ifFalse: [ self error: 'Image directory does not exist: ' , directory fullName. ].
	directory basename = 'glamoroustoolkit'
		ifTrue: [ iceberg := directory / 'pharo-local' / 'iceberg'.
			expected := directory parent / 'gitreps'.
			(iceberg exists
				and: [ expected exists
						and: [ (self normalizedDirectory: iceberg) = (self normalizedDirectory: expected). ]. ])
				ifTrue: [ directory := directory parent. ]. ].
	(self git isValidFullRefName: 'refs/heads/gt-images/' , directory basename)
		ifFalse: [ self error: 'Invalid image branch for: ' , directory fullName. ].
	^ GtGitImageWorkspace new
		manager: self;
		directory: directory;
		worktrees: #();
		yourself.
]

{ #category : #queries }
GtGitImageWorktrees >> workspaces [
	| groups |
	groups := Dictionary new.
	self registrations
		do: [ :each | 
			each workspaceDirectory
				ifNotNil: [ :root | (groups at: root parent ifAbsentPut: [ OrderedCollection new. ]) add: each. ]. ].
	^ (groups associations
		collect: [ :association | 
			GtGitImageWorkspace new
				manager: self;
				directory: association key;
				worktrees: association value asArray;
				yourself. ]) asArray
		sorted: [ :a :b | a directory fullName < b directory fullName. ].
]

{ #category : #private }
GtGitImageWorktrees >> worktreesAt: directory entry: entry [
	^ self
		parseWorktrees: (self
				gitRawAt: directory
				args: #('worktree' 'list' '--porcelain' '-z'))
		repository: entry repositoryPath
		directory: directory.
]
