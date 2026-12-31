Class {
	#name : #GtGitImageWorktreesExamples,
	#superclass : #Object,
	#category : #'GToolkit4Git-Examples'
}

{ #category : #testing }
GtGitImageWorktreesExamples class >> isAbstract [
	^ self isSupportedPlatform not.
]

{ #category : #testing }
GtGitImageWorktreesExamples class >> isSupportedPlatform [
	^ OSPlatform current isLinux.
]

{ #category : #private }
GtGitImageWorktreesExamples >> advanceIntegrationOriginFor: manager file: file contents: contents [
	| root |
	root := manager cacheDirectory parent.
	self
		commitFile: file
		contents: contents
		in: root / 'origin'.
	manager
		gitRawAt: root / 'integration.git'
		args: {'fetch'.
				(root / 'origin') fullName.
				'refs/heads/main:refs/heads/main'}.
	^ manager commitFor: 'refs/heads/main' in: root / 'integration.git'.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> affectedWorkspacesView [
	<gtExample>
	| result view |
	result := self multiImageBranchRemoval.
	view := result gtWorkspacesFor: GtPhlowView empty.
	self assert: view itemsProviderComputation value equals: result workspaces.
	self assert: view questions isNotEmpty.
	self
		assert: (result workspaces allSatisfy: [ :each | each worktrees isEmpty. ]).
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> aliasAndDetachedTransitions [
	<gtExample>
	| bootstrap manager checkout result |
	bootstrap := self createdBootstrap.
	manager := self managerForResult: bootstrap.
	checkout := bootstrap workspace gitrepsDirectory / 'owner' / 'repo'.
	manager gitRawAt: checkout args: #('symbolic-ref' 'HEAD' 'refs/heads/master').
	result := manager releaseBootstrapIn: bootstrap workspace directory.
	self assert: result isSuccess.
	self
		assert: (manager gitSucceedsAt: checkout args: #('symbolic-ref' '--quiet' 'HEAD')) not.
	result := manager attachIn: bootstrap workspace directory.
	self assert: result isSuccess.
	self
		assert: (manager gitTextAt: checkout args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/gt-images/image'.
	^ result.
]

{ #category : #asserting }
GtGitImageWorktreesExamples >> assertError: aBlock [
	| raised |
	raised := [ aBlock value.
		false. ] on: Error do: [ :error | true. ].
	self assert: raised.
]

{ #category : #private }
GtGitImageWorktreesExamples >> assertNoGenerationStagingFor: output [
	self
		assert: (output parent children
				noneSatisfy: [ :each | each basename beginsWith: '.' , output basename , '.generate.'. ]).
]

{ #category : #examples }
GtGitImageWorktreesExamples >> asynchronousGenerationOperation [
	<gtExample>
	| fixture manager request announcements completed observer |
	fixture := self manifestGenerationFixture.
	manager := fixture at: #manager.
	request := manager operationRequestFor: #generate.
	request
		sourcePath: (fixture at: #source) fullName;
		outputPath: (fixture at: #output) fullName.
	announcements := 0.
	completed := nil.
	observer := Object new.
	manager announcer
		when: GtGitImageWorktreesChanged
		do: [ :announcement | 
			announcements := announcements + 1.
			self assert: request isRunning not.
			self assert: request result notNil. ]
		for: observer.
	[ (request startWithCompletion: [ :result | completed := result. ]) wait.
	self assert: request result isSuccess.
	self assert: request result == completed.
	self assert: request isRunning not.
	self assert: announcements equals: 1.
	self assert: manager operationResults first == request result.
	self
		assert: (manager manifestEntriesFrom: (fixture at: #output)) size
		equals: 1. ] ensure: [ manager announcer unsubscribe: observer. ].
	^ request.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> asynchronousOperationCapturesConfigurationAndPreventsDuplicates [
	<gtExample>
	| manager image request first second |
	manager := self lifecycleFixture.
	image := manager cacheDirectory parent / 'captured-image'.
	request := self
			operationFor: #create
			manager: manager
			image: image.
	manager
		withCacheLockDo: [ first := request startWithCompletion: [  ].
			self waitUntil: [ request isRunning. ].
			request
				imagePath: (manager cacheDirectory parent / 'edited-after-run') fullName.
			second := request
					startWithCompletion: [ self error: 'Duplicate completion must not run'. ].
			self assert: first == second. ].
	first wait.
	self assert: request result isSuccess.
	self assert: request isRunning not.
	self assert: (image / 'gitreps' / 'owner' / 'repo') isDirectory.
	self assert: (manager cacheDirectory parent / 'edited-after-run') exists not.
	self assert: manager operationResults size equals: 1.
	^ request.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> asynchronousOperationFailuresAreRetained [
	<gtExample>
	| manager request results |
	manager := self lifecycleFixture.
	results := OrderedCollection new.
	request := manager operationRequestFor: #generate.
	(request startWithCompletion: [  ]) wait.
	results add: request result.
	self assert: (request result failed first at: #phase) equals: #configuration.
	request := manager operationRequestFor: #generate.
	request
		sourcePath: (manager cacheDirectory parent / 'missing source') fullName;
		outputPath: (manager cacheDirectory parent / 'output.tsv') fullName.
	(request startWithCompletion: [  ]) wait.
	results add: request result.
	self assert: request isRunning not.
	self assert: (results allSatisfy: [ :each | each isSuccess not. ]).
	self assert: manager operationResults size equals: 2.
	self assert: (manager cacheDirectory parent / 'output.tsv') exists not.
	^ manager.
]

{ #category : #'examples - contextual attach' }
GtGitImageWorktreesExamples >> attachWorkerWaitingFor: aManager [
	^ Process allInstances
		anySatisfy: [ :process | 
			| context |
			context := process suspendedContext.
			context notNil
				and: [ (context
						findContextSuchThat: [ :frame | 
							frame selector = #acquireCacheLock:using:
								and: [ (frame receiver isKindOf: GtGitImageWorktrees)
										and: [ frame receiver cacheDirectory = aManager cacheDirectory. ]. ]. ])
						notNil. ]. ].
]

{ #category : #examples }
GtGitImageWorktreesExamples >> attachedImage [
	<gtExample>
	| bootstrap workspace manager result checkout staged before |
	bootstrap := self createdBootstrap.
	workspace := bootstrap workspace.
	manager := GtGitImageWorktrees new
			cacheDirectory: workspace directory parent / 'cache';
			defaultManifest: workspace directory parent / 'manifest.tsv';
			yourself.
	checkout := workspace gitrepsDirectory / 'owner' / 'repo'.
	checkout / 'sample.txt'
		writeStreamDo: [ :stream | 
			stream
				nextPutAll: 'staged';
				lf. ].
	manager gitRawAt: checkout args: #('add' '--' 'sample.txt').
	checkout / 'sample.txt'
		writeStreamDo: [ :stream | 
			stream
				nextPutAll: 'unstaged';
				lf. ].
	before := manager gitRawAt: checkout args: #('status' '--porcelain' '-z').
	staged := manager gitRawAt: checkout args: #('diff' '--cached' '--binary').
	result := manager attachIn: workspace directory.
	self assert: result isSuccess.
	self
		assert: (manager gitTextAt: checkout args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/gt-images/image'.
	self
		assert: (manager gitRawAt: checkout args: #('status' '--porcelain' '-z'))
		equals: before.
	self
		assert: (manager gitRawAt: checkout args: #('diff' '--cached' '--binary'))
		equals: staged.
	self
		assert: (manager
				gitTextAt: checkout
				args: #('config' '--get' 'branch.gt-images/image.gtIntegrationRef'))
		equals: 'refs/remotes/origin/main'.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> attachedTwoRepositoryFixture [
	<gtExample>
	| manager result |
	manager := self twoRepositoryFixture.
	result := manager createIn: manager cacheDirectory parent / 'image'.
	self assert: result isSuccess.
	^ result.
]

{ #category : #'examples - auto configuration' }
GtGitImageWorktreesExamples >> autoConfigurationDiscoversCache [
	<gtExample>
	| fixture image manager |
	fixture := self lifecycleFixture.
	image := fixture cacheDirectory parent / 'image'.
	self assert: (fixture createIn: image) isSuccess.
	manager := GtGitImageWorktrees basicNew
			autoConfigureIn: image
			environment: Dictionary new.
	self assert: manager cacheDirectory equals: fixture cacheDirectory.
	self
		assert: manager defaultManifest
		equals: fixture cacheDirectory parent / 'gt-gitreps-manifest.tsv'.
	self assert: manager defaultManifest exists not.
	self
		assert: (manager configurationEvidence includes: #cacheOrigin -> #worktrees).
	self
		assert: (manager configurationEvidence noneSatisfy: [ :each | each key = #error. ]).
	^ manager.
]

{ #category : #'examples - auto configuration' }
GtGitImageWorktreesExamples >> autoConfigurationEvidenceView [
	<gtExample>
	| manager view rows |
	manager := self autoConfigurationDiscoversCache.
	view := manager gtConfigurationEvidenceFor: GtPhlowView empty.
	rows := view itemsProviderComputation value.
	self assert: (rows includes: #cacheOrigin -> #worktrees).
	self assert: (rows includes: #manifestExists -> false).
	self assert: (rows anySatisfy: [ :each | each key = 'owner/repo'. ]).
	^ manager.
]

{ #category : #'examples - auto configuration' }
GtGitImageWorktreesExamples >> autoConfigurationInstalledAndSymlinkedImage [
	<gtExample>
	| fixture image installed alias manager |
	fixture := self lifecycleFixture.
	image := fixture cacheDirectory parent / 'image'.
	self assert: (fixture createIn: image) isSuccess.
	installed := (image / 'glamoroustoolkit' / 'pharo-local') ensureCreateDirectory.
	self link: (image / 'gitreps') fullName to: installed / 'iceberg'.
	alias := fixture cacheDirectory parent / 'image-alias'.
	self link: (image / 'glamoroustoolkit') fullName to: alias.
	manager := GtGitImageWorktrees basicNew
			autoConfigureIn: alias
			environment: Dictionary new.
	self assert: manager cacheDirectory equals: fixture cacheDirectory.
	self
		assert: (manager configurationEvidence noneSatisfy: [ :each | each key = #error. ]).
	^ manager.
]

{ #category : #'examples - auto configuration' }
GtGitImageWorktreesExamples >> autoConfigurationOrdinaryCheckoutDoesNotDiscover [
	<gtExample>
	| fixture image ordinary manager |
	fixture := self lifecycleFixture.
	image := fixture cacheDirectory parent / 'ordinary-image'.
	ordinary := (image / 'gitreps' / 'owner' / 'ordinary') ensureCreateDirectory.
	(IceGitCliRepository on: ordinary)
		runGitWithArgs: #('init' '--initial-branch=main').
	manager := GtGitImageWorktrees basicNew
			autoConfigureIn: image
			environment: Dictionary new.
	self assertError: [ manager cacheDirectory. ].
	self assert: manager defaultManifest isNil.
	self
		assert: (manager configurationEvidence includes: #ordinaryCheckout -> ordinary).
	^ manager.
]

{ #category : #'examples - auto configuration' }
GtGitImageWorktreesExamples >> autoConfigurationPreservesExplicitSettings [
	<gtExample>
	| manager root manifest |
	root := (FileLocator temp / UUID new asString) asFileReference.
	manifest := root / 'selected.tsv'.
	manager := GtGitImageWorktrees basicNew
			cacheDirectory: root / 'explicit';
			defaultManifest: manifest;
			yourself.
	manager
		autoConfigureIn: root
		environment: {'GT_GITREPS_CACHE' -> (root / 'environment') fullName} asDictionary.
	self assert: manager cacheDirectory equals: root / 'explicit'.
	self assert: manager defaultManifest equals: manifest.
	self
		assert: (manager configurationEvidence includes: #cacheOrigin -> #explicit).
	self assert: root exists not.
	^ manager.
]

{ #category : #'examples - auto configuration' }
GtGitImageWorktreesExamples >> autoConfigurationPreservesUnusualPaths [
	<gtExample>
	| fixture cache image manager |
	fixture := self lifecycleFixture.
	cache := fixture cacheDirectory parent
			/ ('cache with space' , String lf , 'and newline').
	fixture cacheDirectory: cache.
	image := cache parent / ('parent with space' , String lf , 'and newline')
			/ 'image'.
	self assert: (fixture createIn: image) isSuccess.
	manager := GtGitImageWorktrees basicNew
			autoConfigureIn: image
			environment: Dictionary new.
	self assert: manager cacheDirectory equals: cache.
	self
		assert: (manager configurationEvidence noneSatisfy: [ :each | each key = #error. ]).
	^ manager.
]

{ #category : #'examples - auto configuration' }
GtGitImageWorktreesExamples >> autoConfigurationRecomputesDerivedManifest [
	<gtExample>
	| root manager firstManifest secondManifest |
	root := (FileLocator temp / UUID new asString) asFileReference.
	manager := GtGitImageWorktrees basicNew
			autoConfigureIn: root
			environment: {'GT_GITREPS_CACHE' -> (root / 'first' / 'cache') fullName} asDictionary.
	firstManifest := manager defaultManifest.
	self assert: firstManifest equals: root / 'first' / 'gt-gitreps-manifest.tsv'.
	manager
		autoConfigureIn: root
		environment: {'GT_GITREPS_CACHE' -> (root / 'second' / 'cache') fullName} asDictionary.
	secondManifest := manager defaultManifest.
	self assert: secondManifest equals: root / 'second' / 'gt-gitreps-manifest.tsv'.
	self assert: firstManifest ~= secondManifest.
	manager autoConfigureIn: root environment: Dictionary new.
	self assertError: [ manager cacheDirectory. ].
	self assert: manager defaultManifest isNil.
	manager defaultManifest: firstManifest.
	manager
		autoConfigureIn: root
		environment: {'GT_GITREPS_CACHE' -> (root / 'second' / 'cache') fullName} asDictionary.
	self assert: manager defaultManifest equals: firstManifest.
	manager autoConfigureIn: root environment: Dictionary new.
	self assertError: [ manager cacheDirectory. ].
	self assert: manager defaultManifest equals: firstManifest.
	self
		assert: (manager configurationEvidence includes: #manifestOrigin -> #explicit).
	self assert: root exists not.
	^ manager.
]

{ #category : #'examples - auto configuration' }
GtGitImageWorktreesExamples >> autoConfigurationRejectsAmbiguousCaches [
	<gtExample>
	| fixture other image checkout manager |
	fixture := self lifecycleFixture.
	image := fixture cacheDirectory parent / 'image'.
	self assert: (fixture createIn: image) isSuccess.
	other := self lifecycleFixture.
	checkout := image / 'gitreps' / 'owner' / 'other'.
	(IceGitCliRepository on: other cacheDirectory parent / 'origin')
		runGitWithArgs: {'clone'.
				'--bare'.
				(other cacheDirectory parent / 'origin') fullName.
				(other cacheDirectory / 'owner' / 'other') ensureCreateDirectory fullName}.
	(IceGitCliRepository on: other cacheDirectory / 'owner' / 'other')
		runGitWithArgs: {'worktree'.
				'add'.
				'--detach'.
				checkout fullName}.
	manager := GtGitImageWorktrees basicNew
			autoConfigureIn: image
			environment: Dictionary new.
	self assertError: [ manager cacheDirectory. ].
	self assert: manager defaultManifest isNil.
	self
		assert: (manager configurationEvidence
				anySatisfy: [ :each | 
					each key = #error
						and: [ each value includesSubstring: 'Several central caches'. ]. ]).
	^ manager.
]

{ #category : #'examples - auto configuration' }
GtGitImageWorktreesExamples >> autoConfigurationRejectsUnrecognizedLayout [
	<gtExample>
	| fixture image manager |
	fixture := self lifecycleFixture.
	image := fixture cacheDirectory parent / 'image'.
	(IceGitCliRepository on: fixture cacheDirectory parent / 'origin')
		runGitWithArgs: {'worktree'.
				'add'.
				'--detach'.
				(image / 'gitreps' / 'owner' / 'repo') fullName}.
	manager := GtGitImageWorktrees basicNew
			autoConfigureIn: image
			environment: Dictionary new.
	self assertError: [ manager cacheDirectory. ].
	self
		assert: (manager configurationEvidence
				anySatisfy: [ :each | 
					each key = #error
						and: [ each value includesSubstring: 'Unrecognized bare cache layout'. ]. ]).
	^ manager.
]

{ #category : #'examples - auto configuration' }
GtGitImageWorktreesExamples >> autoConfigurationRespectsConfigurationForm [
	<gtExample>
	| manager root manifest |
	manager := self autoConfigurationDiscoversCache.
	root := manager cacheDirectory parent.
	manifest := root / 'selected.tsv'.
	manager defaultManifestPath: manifest fullName.
	manager
		autoConfigureIn: root / 'missing-image'
		environment: {'GT_GITREPS_CACHE' -> (root / 'environment-cache') fullName} asDictionary.
	self assert: manager defaultManifest equals: manifest.
	self
		assert: (manager configurationEvidence includes: #manifestOrigin -> #explicit).
	manager cacheDirectoryPath: (root / 'explicit-cache') fullName.
	manager autoConfigureIn: root / 'missing-image' environment: Dictionary new.
	self assert: manager cacheDirectory equals: root / 'explicit-cache'.
	manager cacheDirectoryPath: ''.
	manager
		autoConfigureIn: root / 'missing-image'
		environment: {'GT_GITREPS_CACHE' -> (root / 'environment-cache') fullName} asDictionary.
	self assert: manager cacheDirectory equals: root / 'environment-cache'.
	^ manager.
]

{ #category : #'examples - auto configuration' }
GtGitImageWorktreesExamples >> autoConfigurationUsesEnvironment [
	<gtExample>
	| manager root |
	root := (FileLocator temp / UUID new asString) asFileReference.
	manager := GtGitImageWorktrees basicNew
			autoConfigureIn: root
			environment: {'GT_GITREPS_CACHE' -> (root / 'cache') fullName} asDictionary.
	self assert: manager cacheDirectory equals: root / 'cache'.
	self
		assert: (manager configurationEvidence includes: #cacheOrigin -> #environment).
	self assert: manager defaultManifest equals: root / 'gt-gitreps-manifest.tsv'.
	self assert: root exists not.
	^ manager.
]

{ #category : #'examples - auto configuration' }
GtGitImageWorktreesExamples >> autoConfigurationWithoutLinkedWorktrees [
	<gtExample>
	| root manager |
	root := (FileLocator temp / UUID new asString) ensureCreateDirectory.
	manager := GtGitImageWorktrees basicNew
			autoConfigureIn: root
			environment: Dictionary new.
	self assertError: [ manager cacheDirectory. ].
	self assert: manager defaultManifest isNil.
	self assert: root children isEmpty.
	self
		assert: (manager configurationEvidence anySatisfy: [ :each | each key = #error. ]).
	^ manager.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> bootstrapOwnership [
	<gtExample>
	| bootstrap manager result second firstCheckout |
	bootstrap := self createdBootstrap.
	manager := self managerForResult: bootstrap.
	firstCheckout := bootstrap workspace gitrepsDirectory / 'owner' / 'repo'.
	second := manager cacheDirectory parent / 'second'.
	result := manager createIn: second bootstrap: true.
	self assert: result isSuccess not.
	self assert: result isPartial.
	self assert: (second / 'gitreps' / 'owner' / 'repo') exists not.
	self
		assert: (manager gitTextAt: firstCheckout args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/main'.
	self
		assert: (manager releaseBootstrapIn: bootstrap workspace directory) isSuccess.
	result := manager createIn: second bootstrap: true.
	self assert: result isSuccess.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> branchDeletionFailureIsReported [
	<gtExample>
	| created manager image repository branchLock result |
	created := self createdAttached.
	manager := self managerForResult: created.
	image := created workspace directory.
	repository := manager cacheDirectory / 'owner' / 'repo'.
	branchLock := repository / 'refs' / 'heads' / 'gt-images' / 'image.lock'.
	branchLock writeStreamDo: [ :stream | stream nextPutAll: 'fixture'. ].
	[ result := manager
			removeFrom: image
			repositories: #()
			force: false
			deleteBranches: true.
	self assert: result isPartial.
	self
		assert: (result failed anySatisfy: [ :each | (each at: #phase) = #deleteBranch. ]).
	self assert: result workspace worktrees isEmpty.
	self
		assert: (manager commitFor: 'refs/heads/gt-images/image' in: repository) notNil. ]
		ensure: [ branchLock exists ifTrue: [ branchLock delete. ]. ].
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> branchRemovalPreflightsAllDirtyCheckouts [
	<gtExample>
	| created manager image result |
	created := self attachedTwoRepositoryFixture.
	manager := self managerForResult: created.
	image := created workspace directory.
	image / 'gitreps' / 'owner' / 'two' / 'untracked.txt'
		writeStreamDo: [ :stream | stream nextPutAll: 'keep'. ].
	result := manager
			removeBranch: 'gt-images/image'
			repositories: #()
			force: false
			deleteBranches: true.
	self assert: result isSuccess not.
	self assert: result completed isEmpty.
	self assert: (image / 'gitreps' / 'owner' / 'one') isDirectory.
	self assert: (image / 'gitreps' / 'owner' / 'two') isDirectory.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> branchRemovalPreflightsAllRepositories [
	<gtExample>
	| created manager image directory origin result |
	created := self createdAttached.
	manager := self managerForResult: created.
	image := created workspace directory.
	directory := manager cacheDirectory / 'owner' / 'invalid'.
	origin := manager cacheDirectory parent / 'origin'.
	manager
		gitRawAt: origin
		args: {'clone'.
				origin fullName.
				directory fullName}.
	result := manager
			removeBranch: 'gt-images/image'
			repositories: #('owner/repo' 'owner/invalid')
			force: true
			deleteBranches: true.
	self assert: result isSuccess not.
	self assert: result completed isEmpty.
	self assert: (image / 'gitreps' / 'owner' / 'repo') isDirectory.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> branchRemovalRejectsRewrittenScopeAfterScheduling: afterScheduling [
	| request manager target path moved current before promise outcome mutate |
	request := self contextualBranchRemovalFixture.
	manager := request manager.
	target := request targets first.
	request targets second selected: false.
	path := target registrations first checkoutDirectory.
	moved := manager cacheDirectory parent / 'not-reviewed-path'.
	before := target identity.
	mutate := [ manager
			gitRawAt: target centralDirectory
			args: {'worktree'.
					'move'.
					path fullName.
					moved fullName}.
		current := target
				stateFor: (target registrationsWith: manager branch: request branch)
				with: manager.
		target identity third
			replaceFrom: 1
			to: current size
			with: current
			startingAt: 1.
		target pathRows first second at: 1 put: moved fullName.
		self assert: target identity equals: before.
		target instVarNamed: 'reviewedState' put: current.
		self assert: target identity ~= before. ].
	afterScheduling
		ifTrue: [ manager
				withCacheLockDo: [ promise := request startWithCompletion: [  ].
					self assert: request isRunning.
					mutate value. ].
			promise wait.
			outcome := request result. ]
		ifFalse: [ mutate value.
			outcome := request execute. ].
	self assert: outcome isSuccess not.
	self assert: outcome completed isEmpty.
	self assert: moved exists.
	self assert: path exists not.
	self assert: manager registrations size equals: 3.
	self assert: (manager registrations allSatisfy: #exists).
	self assert: manager operationResults first == outcome.
	^ request.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> centralPreflight [
	<gtExample>
	| bootstrap manager result original |
	bootstrap := self createdBootstrap.
	manager := self managerForResult: bootstrap.
	original := manager
			commitFor: 'refs/heads/main'
			in: manager cacheDirectory / 'owner' / 'repo'.
	self
		writeManifestFor: manager
		rows: {{'owner/new'.
					(manager cacheDirectory parent / 'origin') fullName.
					'refs/remotes/origin/main'}.
				{'owner/repo'.
					(manager cacheDirectory parent / 'different-origin') fullName.
					'refs/remotes/origin/main'}}.
	result := manager createIn: manager cacheDirectory parent / 'other'.
	self assert: result isSuccess not.
	self assert: result completed isEmpty.
	self assert: (manager cacheDirectory / 'owner' / 'new') exists not.
	self
		assert: (manager
				commitFor: 'refs/heads/main'
				in: manager cacheDirectory / 'owner' / 'repo')
		equals: original.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> cleanupPreservesNonemptyParents [
	<gtExample>
	| created manager image owner result |
	created := self createdAttached.
	manager := self managerForResult: created.
	image := created workspace directory.
	owner := image / 'gitreps' / 'owner'.
	owner / 'keep.txt' writeStreamDo: [ :stream | stream nextPutAll: 'keep'. ].
	result := manager removeFrom: image.
	self assert: result isSuccess.
	self assert: owner isDirectory.
	self assert: (owner / 'keep.txt') contents equals: 'keep'.
	self assert: image isDirectory.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> cleanupPreservesSymlinkParents [
	<gtExample>
	| root actual owner linked registration manager |
	root := (FileLocator temp / self class name / UUID new asString)
			ensureCreateDirectory.
	actual := (root / 'actual') ensureCreateDirectory.
	linked := root / 'gitreps'.
	self link: actual fullName to: linked.
	owner := (linked / 'owner') ensureCreateDirectory.
	registration := GtGitImageRegisteredWorktree new
			repositoryPath: 'owner/repo';
			checkoutDirectory: owner / 'repo';
			yourself.
	manager := GtGitImageWorktrees new.
	manager cleanupParentsOf: registration.
	self assert: linked isSymlink.
	self assert: owner isDirectory.
	^ registration.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> collidingBranchRegistrationsRefuseRemoval [
	<gtExample>
	| created manager repository duplicate output result checkout |
	created := self createdAttached.
	manager := self managerForResult: created.
	repository := manager cacheDirectory / 'owner' / 'repo'.
	duplicate := repository parent / 'collision'.
	output := GtExternalProcessBuilder new
			command: 'cp';
			args: {'-a'.
					'--'.
					repository fullName.
					duplicate fullName};
			output.
	self assert: output status isSuccess.
	checkout := created workspace gitrepsDirectory / 'owner' / 'repo'.
	self assert: manager registrations size equals: 2.
	result := manager
			removeBranch: 'gt-images/image'
			repositories: nil
			force: true
			deleteBranches: true.
	self assert: result isSuccess not.
	self assert: result completed isEmpty.
	self assert: checkout isDirectory.
	self assert: manager registrations size equals: 2.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> collidingRegistrations [
	<gtExample>
	| manager first second bytes registrations checkout |
	manager := GtGitImageWorktrees new.
	checkout := FileLocator temp / 'image' / 'gitreps' / 'owner' / 'repo'.
	bytes := (Character null asString
			join: {'worktree ' , checkout fullName.
					'HEAD abc'.
					'branch refs/heads/one'.
					''.
					''}) utf8Encoded.
	first := manager
			parseWorktrees: bytes
			repository: 'owner/one'
			directory: (FileLocator temp / 'central-one') asFileReference.
	second := manager
			parseWorktrees: bytes
			repository: 'owner/two'
			directory: (FileLocator temp / 'central-two') asFileReference.
	registrations := first , second.
	self assert: registrations size equals: 2.
	self assert: (manager uniqueCheckouts: registrations) size equals: 1.
	self
		assert: registrations first centralDirectory ~= registrations second centralDirectory.
	^ registrations.
]

{ #category : #private }
GtGitImageWorktreesExamples >> commitFile: name contents: contents in: directory [
	| repository |
	directory / name
		writeStreamDo: [ :stream | 
			stream
				truncate;
				nextPutAll: contents. ].
	repository := IceGitCliRepository on: directory.
	repository
		runGitWithArgs: {'add'.
				'--'.
				name}.
	GtGitImageWorktreeExamples new commit: 'Fixture change: ' , name in: repository.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> configuration [
	<gtExample>
	| manager configured expected manifest |
	manager := GtGitImageWorktrees new.
	expected := OSEnvironment current at: 'GT_GITREPS_CACHE' ifAbsent: [ ''. ].
	expected
		ifNotEmpty: [ self
				assert: manager cacheDirectory
				equals: (manager normalizedDirectory: expected). ].
	configured := FileLocator temp / 'custom-worktree-cache'.
	manifest := FileLocator temp / 'custom-manifest.tsv'.
	manager
		cacheDirectory: configured;
		defaultManifest: manifest.
	self assert: manager cacheDirectory equals: configured asFileReference.
	self assert: manager defaultManifest equals: manifest.
	^ manager.
]

{ #category : #'examples - contextual operations' }
GtGitImageWorktreesExamples >> contextualApplicability [
	<gtExample>
	| manager missing detached foreign owned |
	manager := self discovery.
	missing := manager registrations detect: [ :each | each exists not. ].
	self
		assert: (missing operationUnavailableReasonFor: #pullOrigin)
		equals: 'Checkout directory is missing.'.
	self
		assert: (missing contextualMenuActionsFor: #(pullOrigin pushOrigin)) isEmpty.
	detached := (manager registrations detect: #exists) shallowCopy.
	detached branch: nil.
	self
		assert: (detached operationUnavailableReasonFor: #pullOrigin)
		equals: 'Detached checkout has no image branch to integrate.'.
	foreign := self foreignCheckout.
	self
		assert: (foreign operationUnavailableReasonFor: #pushOrigin)
		equals: 'Checkout belongs to a different repository.'.
	owned := (self managerForResult: self createdAttached) registrations first.
	self assert: (owned operationUnavailableReasonFor: #pullOrigin) isNil.
	self
		assert: (owned contextualMenuActionsFor: #(pullOrigin pushOrigin)) size
		equals: 2.
	self assert: owned contextualMenuActions size equals: 4.
	^ {missing.
		detached.
		foreign.
		owned}.
]

{ #category : #'examples - contextual attach' }
GtGitImageWorktreesExamples >> contextualAttachAliasDetachedAndAlreadyAttached [
	<gtExample>
	| request manager checkout commit result |
	request := self contextualAttachFixture.
	manager := request manager.
	checkout := manager registrations first checkoutDirectory.
	manager gitRawAt: checkout args: #('symbolic-ref' 'HEAD' 'refs/heads/master').
	request refreshTargets.
	self assert: request execute isSuccess.
	request refreshTargets.
	self
		assert: (request targets first sixth includesSubstring: 'already attached').
	result := request execute.
	self assert: result skipped size equals: 1.
	commit := manager commitFor: 'HEAD' in: checkout.
	manager
		gitRawAt: checkout
		args: {'update-ref'.
				'--no-deref'.
				'HEAD'.
				commit}.
	request refreshTargets.
	self assert: request targets first third equals: ''.
	self assert: request execute isSuccess.
	self assert: (manager commitFor: 'HEAD' in: checkout) equals: commit.
	^ request.
]

{ #category : #'examples - contextual attach' }
GtGitImageWorktreesExamples >> contextualAttachCentralPreflightBlocksWholePlan [
	<gtExample>
	| manager image central origin request checkouts heads files scripter |
	manager := self twoRepositoryFixture.
	image := manager cacheDirectory parent / 'image'.
	self assert: (manager createIn: image bootstrap: true) isSuccess.
	central := manager cacheDirectory / 'owner/two'.
	origin := manager
			gitTextAt: central
			args: #('config' '--get' 'remote.origin.url').
	checkouts := {image / 'gitreps/owner/one'.
			image / 'gitreps/owner/two'}.
	heads := checkouts collect: [ :each | manager commitFor: 'HEAD' in: each. ].
	files := checkouts collect: [ :each | (each / 'sample.txt') contents. ].
	manager
		gitRawAt: central
		args: #('config' 'remote.origin.url' '/invalid/other-origin').
	request := (manager workspaceIn: image) operationRequestFor: #attach.
	self assert: request unavailableReason notNil.
	self
		assert: (request unavailableReason includesSubstring: 'no transitions will run').
	self assert: (request unavailableReason includesSubstring: 'owner/two').
	self assert: request targets size equals: 2.
	self
		assert: (request targets
				allSatisfy: [ :row | row sixth beginsWith: 'Blocked: no transitions'. ]).
	self
		assert: (request targets
				allSatisfy: [ :row | (row at: 9) = 'No integration setting change'. ]).
	scripter := BlScripter new
			model: request;
			element: (request gtMagritteFor: GtPhlowView empty) asElement;
			yourself.
	scripter pulseUntilReady.
	self assert: request execute isSuccess not.
	self assert: request result completed isEmpty.
	self
		assert: (checkouts collect: [ :each | manager commitFor: 'HEAD' in: each. ])
		equals: heads.
	self
		assert: (checkouts collect: [ :each | (each / 'sample.txt') contents. ])
		equals: files.
	checkouts
		do: [ :each | 
			self
				assert: (manager gitTextAt: each args: #('symbolic-ref' 'HEAD'))
				equals: 'refs/heads/main'. ].
	manager
		gitRawAt: central
		args: {'config'.
				'remote.origin.url'.
				origin}.
	self assert: request execute isSuccess not.
	request refreshTargets.
	self assert: request unavailableReason isNil.
	self assert: request execute isSuccess.
	^ {request.
		scripter}.
]

{ #category : #'examples - contextual attach' }
GtGitImageWorktreesExamples >> contextualAttachCompleteManifestAndSkips [
	<gtExample>
	| manager created image checkout origin request result |
	manager := self twoRepositoryFixture.
	image := manager cacheDirectory parent / 'image'.
	created := manager createIn: image bootstrap: true.
	self assert: created isSuccess.
	checkout := image / 'gitreps/owner/two'.
	manager
		gitRawAt: checkout
		args: #('symbolic-ref' 'HEAD' 'refs/heads/unrelated').
	origin := (manager cacheDirectory parent / 'origin') fullName.
	self
		writeManifestFor: manager
		rows: {{'owner/one'.
					origin.
					'refs/remotes/origin/main'}.
				{'owner/two'.
					origin.
					'refs/remotes/origin/main'}.
				{'owner/missing'.
					origin.
					'refs/remotes/origin/main'}}.
	request := (manager workspaceIn: image) operationRequestFor: #attach.
	self assert: request targets size equals: 3.
	self assert: (request targets second sixth beginsWith: 'Skip unrelated').
	self
		assert: (request targets third sixth includesSubstring: 'missing or foreign').
	result := request execute.
	self assert: result isSuccess.
	self assert: result skipped size equals: 2.
	self
		assert: (manager gitTextAt: image / 'gitreps/owner/one' args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/gt-images/image'.
	self
		assert: (manager gitTextAt: checkout args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/unrelated'.
	self assert: (image / 'gitreps/owner/missing') exists not.
	^ request.
]

{ #category : #'examples - contextual attach' }
GtGitImageWorktreesExamples >> contextualAttachConfigurationRequiresReview [
	<gtExample>
	| request manager original alternative form memento description before action host |
	request := self contextualAttachFixture.
	manager := request manager.
	original := request manifestPath copy.
	alternative := manager cacheDirectory parent / 'reviewed-alternative.tsv'.
	alternative
		writeStreamDo: [ :stream | stream nextPutAll: manager defaultManifest contents. ].
	form := request contextualFormElement.
	memento := form userData at: GtMagritteViewModel gtMementoSymbol.
	description := request magritteDescription
			detect: [ :each | each accessor selector = #manifestPath. ].
	memento write: alternative fullName using: description.
	self assert: request manifestPath equals: original.
	memento commit.
	self assert: request execute isSuccess not.
	before := request targets.
	action := request gtActionRefreshTargetsFor: GtPhlowAction new.
	host := action asElement: [ :button | button. ] withHostElement: form.
	action performActionOn: host.
	self assert: request targets equals: before.
	self assert: request execute isSuccess.
	^ request.
]

{ #category : #'examples - contextual attach' }
GtGitImageWorktreesExamples >> contextualAttachFixture [
	<gtExample>
	| fixture manager |
	fixture := self createdBootstrap.
	manager := self managerForResult: fixture.
	^ (manager workspaceIn: fixture workspace directory)
		operationRequestFor: #attach.
]

{ #category : #'examples - contextual attach' }
GtGitImageWorktreesExamples >> contextualAttachFromRenderedConfirmation [
	<gtExample>
	| request manager checkout beforeHead beforeStatus beforeFiles scripter first second changes |
	request := self contextualAttachFixture.
	manager := request manager.
	checkout := manager registrations first checkoutDirectory.
	checkout / 'sample.txt'
		writeStreamDo: [ :stream | stream nextPutAll: 'dirty tracked contents'. ].
	checkout / 'untracked.txt'
		writeStreamDo: [ :stream | stream nextPutAll: 'keep me'. ].
	beforeHead := manager commitFor: 'HEAD' in: checkout.
	beforeStatus := manager
			gitRawAt: checkout
			args: #('status' '--porcelain=v1' '-z').
	beforeFiles := {(checkout / 'sample.txt') contents.
			(checkout / 'untracked.txt') contents}.
	changes := OrderedCollection new.
	manager announcer
		when: GtGitImageWorktreesChanged
		do: [ :event | changes add: event. ]
		for: changes.
	scripter := BlScripter new
			model: request;
			element: (request gtMagritteFor: GtPhlowView empty) asElement;
			yourself.
	manager
		withCacheLockDo: [ scripter
				clickStep: [ :step | 
					step
						// (GtMagritteActionElementId new description: request magritteAcceptAction). ].
			self waitUntil: [ request promise notNil. ].
			first := request promise.
			request imagePath: 'edited-after-scheduling'.
			second := request
					startWithCompletion: [ self error: 'Duplicate completion'. ].
			self assert: first == second. ].
	first wait.
	scripter pulseUntilReady.
	self assert: request result isSuccess.
	self assert: (manager commitFor: 'HEAD' in: checkout) equals: beforeHead.
	self
		assert: (manager gitRawAt: checkout args: #('status' '--porcelain=v1' '-z'))
		equals: beforeStatus.
	self
		assert: {(checkout / 'sample.txt') contents.
				(checkout / 'untracked.txt') contents}
		equals: beforeFiles.
	self
		assert: (manager gitTextAt: checkout args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/gt-images/image'.
	self assert: manager operationResults first == request result.
	self assert: changes size equals: 1.
	manager announcer unsubscribe: changes.
	^ scripter.
]

{ #category : #'examples - contextual attach' }
GtGitImageWorktreesExamples >> contextualAttachMenusOnlyConfirm [
	<gtExample>
	| request manager workspace host spawned menu scripter |
	request := self contextualAttachFixture.
	manager := request manager.
	workspace := manager workspaces first.
	host := BrButton new.
	spawned := OrderedCollection new.
	host when: GtPhlowObjectToSpawn do: [ :event | spawned add: event. ].
	menu := (manager gtImagesFor: GtPhlowView empty)
			contextMenuItemsStencilFromActions
			value: host
			value: workspace
			value: 1.
	self assert: menu itemsCount equals: 4.
	menu items first action
		value: host
		value: nil
		value: nil.
	(workspace gtActionAttachFor: GtPhlowAction new) performActionOn: host.
	self assert: spawned size equals: 2.
	spawned
		do: [ :event | 
			self assert: event tool object class equals: GtGitImageWorktreeAttachOperation.
			self assert: event tool object promise isNil.
			self assert: event tool object imagePath equals: workspace directory fullName.
			self
				assert: event tool object manifestPath
				equals: manager defaultManifestPath. ].
	self assert: manager operationResults isEmpty.
	self
		assert: (manager
				gitTextAt: manager registrations first checkoutDirectory
				args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/main'.
	request := spawned first tool object.
	scripter := BlScripter new
			model: request;
			element: (request gtMagritteFor: GtPhlowView empty) asElement;
			yourself.
	scripter pulseUntilReady.
	^ {request.
		scripter.
		menu}.
]

{ #category : #'examples - contextual attach' }
GtGitImageWorktreesExamples >> contextualAttachPreservesIndexAndDefaultBranch [
	<gtExample>
	| request manager checkout central index beforeIndex beforeMain beforeDefault |
	request := self contextualAttachFixture.
	manager := request manager.
	checkout := manager registrations first checkoutDirectory.
	central := manager cacheDirectory / 'owner/repo'.
	index := (manager gitTextAt: checkout args: #('rev-parse' '--git-path' 'index'))
			asFileReference.
	beforeIndex := index binaryReadStreamDo: #contents.
	beforeMain := manager commitFor: 'refs/heads/main' in: central.
	beforeDefault := manager
			gitTextAt: central
			args: #('symbolic-ref' 'refs/remotes/origin/HEAD').
	self assert: request execute isSuccess.
	self assert: (index binaryReadStreamDo: #contents) equals: beforeIndex.
	self
		assert: (manager commitFor: 'refs/heads/main' in: central)
		equals: beforeMain.
	self
		assert: (manager gitTextAt: central args: #('symbolic-ref' 'refs/remotes/origin/HEAD'))
		equals: beforeDefault.
	^ request.
]

{ #category : #'examples - contextual attach' }
GtGitImageWorktreesExamples >> contextualAttachRefreshCommitsStagedConfiguration [
	<gtExample>
	| request manager alternative form memento description action host original |
	request := self contextualAttachFixture.
	manager := request manager.
	original := request manifestPath copy.
	alternative := manager cacheDirectory parent / 'staged-attach.tsv'.
	alternative
		writeStreamDo: [ :stream | stream nextPutAll: manager defaultManifest contents. ].
	form := request contextualFormElement.
	memento := form userData at: GtMagritteViewModel gtMementoSymbol.
	description := request magritteDescription
			detect: [ :each | each accessor selector = #manifestPath. ].
	memento write: '' using: description.
	self
		assert: ([ request refreshTargets.
			false. ] on: MAValidationError do: [ :error | true. ]).
	self assert: request manifestPath equals: original.
	self assert: (memento readUsing: description) equals: ''.
	memento write: alternative fullName using: description.
	self assert: request manifestPath equals: original.
	action := request gtActionRefreshTargetsFor: GtPhlowAction new.
	host := action asElement: [ :button | button. ] withHostElement: form.
	action performActionOn: host.
	self assert: request manifestPath equals: alternative fullName.
	self assert: request promise isNil.
	self assert: manager operationResults isEmpty.
	self assert: request execute isSuccess.
	^ request.
]

{ #category : #'examples - contextual attach' }
GtGitImageWorktreesExamples >> contextualAttachRefreshesOpenViews [
	<gtExample>
	| request manager workspace branch roots lists pane scripter |
	request := self contextualAttachFixture.
	manager := request manager.
	workspace := manager workspaces first.
	branch := manager branches first.
	roots := {(manager gtWorktreesFor: GtPhlowView empty) asElement.
			(manager gtImagesFor: GtPhlowView empty) asElement.
			(branch gtWorktreesFor: GtPhlowView empty) asElement.
			(workspace gtWorktreesFor: GtPhlowView empty) asElement}.
	pane := BrVerticalPane new
			matchParent;
			yourself.
	roots
		do: [ :each | 
			each height: 100.
			pane addChild: each. ].
	scripter := BlScripter new
			model: request;
			element: pane;
			yourself.
	scripter pulseUntilReady.
	lists := roots
			collect: [ :each | 
				(each isKindOf: BrUngroupedList)
					ifTrue: [ each. ]
					ifFalse: [ (each
							allChildrenBreadthFirstSelect: [ :child | child isKindOf: BrUngroupedList. ])
							first. ]. ].
	self assert: lists first items first branch equals: 'refs/heads/main'.
	self assert: lists third items size equals: 1.
	request startWithCompletion: [  ].
	request promise wait.
	self assert: request result isSuccess.
	scripter pulseUntilReady.
	self
		assert: lists first items first branch
		equals: 'refs/heads/gt-images/image'.
	self assert: lists third items isEmpty.
	self
		assert: lists fourth items first branch
		equals: 'refs/heads/gt-images/image'.
	self
		assert: lists second items first worktrees first branch
		equals: 'refs/heads/gt-images/image'.
	self assert: manager operationResults first == request result.
	^ {request.
		scripter.
		lists}.
]

{ #category : #'examples - contextual attach' }
GtGitImageWorktreesExamples >> contextualAttachRejectsChangedScope [
	<gtExample>
	| request manager checkout original alternative outcome |
	request := self contextualAttachFixture.
	manager := request manager.
	checkout := manager registrations first checkoutDirectory.
	original := manager defaultManifest contents.
	alternative := manager cacheDirectory parent / 'alternative.tsv'.
	alternative writeStreamDo: [ :stream | stream nextPutAll: original. ].
	request manifestPath: alternative fullName.
	outcome := request execute.
	self assert: outcome isSuccess not.
	self assert: outcome completed isEmpty.
	request manifestPath: manager defaultManifestPath.
	manager defaultManifest
		writeStreamDo: [ :stream | 
			stream
				nextPutAll: original;
				nextPutAll: '# changed';
				lf. ].
	self assert: request execute isSuccess not.
	manager defaultManifest
		writeStreamDo: [ :stream | stream nextPutAll: original. ].
	manager gitRawAt: checkout args: #('symbolic-ref' 'HEAD' 'refs/heads/master').
	self assert: request execute isSuccess not.
	self
		assert: (manager gitTextAt: checkout args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/master'.
	request refreshTargets.
	self assert: request execute isSuccess.
	^ request.
]

{ #category : #'examples - contextual attach' }
GtGitImageWorktreesExamples >> contextualAttachRejectsManifestChangeWhileWaiting [
	<gtExample>
	| request manager checkout original promise |
	request := self contextualAttachFixture.
	manager := request manager.
	checkout := manager registrations first checkoutDirectory.
	original := manager defaultManifest contents.
	manager
		withCacheLockDo: [ promise := request startWithCompletion: [  ].
			self waitUntil: [ self attachWorkerWaitingFor: manager. ].
			manager defaultManifest
				writeStreamDo: [ :stream | 
					stream
						nextPutAll: original;
						nextPutAll: '# changed while backend waits';
						lf. ]. ].
	promise wait.
	self assert: request result isSuccess not.
	self assert: request result completed isEmpty.
	self
		assert: ((request result failed first at: #value) messageText
				includesSubstring: 'manifest changed').
	self
		assert: (manager gitTextAt: checkout args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/main'.
	self assert: manager operationResults first == request result.
	^ request.
]

{ #category : #'examples - contextual attach' }
GtGitImageWorktreesExamples >> contextualAttachRejectsParsedManifestRace [
	<gtExample>
	| request manager checkout original changed promise |
	request := self contextualAttachFixture.
	manager := request manager.
	checkout := manager registrations first checkoutDirectory.
	original := manager defaultManifest contents.
	changed := original
			copyReplaceAll: 'refs/remotes/origin/main'
			with: 'refs/remotes/origin/evil'.
	self assert: changed size equals: original size.
	manager defaultManifest
		writeStreamDo: [ :stream | stream nextPutAll: changed. ].
	manager
		withCacheLockDo: [ promise := request startWithCompletion: [  ].
			self waitUntil: [ self attachWorkerWaitingFor: manager. ].
			manager defaultManifest
				writeStreamDo: [ :stream | stream nextPutAll: original. ]. ].
	promise wait.
	self assert: request result isSuccess not.
	self assert: request result completed isEmpty.
	self assert: manager defaultManifest contents equals: original.
	self
		assert: ((request result failed first at: #value) messageText
				includesSubstring: 'parsed manifest changed').
	self
		assert: (manager gitTextAt: checkout args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/main'.
	^ request.
]

{ #category : #'examples - contextual attach' }
GtGitImageWorktreesExamples >> contextualAttachRejectsRefAndRegistrationChanges [
	<gtExample>
	| request manager checkout central extra head |
	request := self contextualAttachFixture.
	manager := request manager.
	checkout := manager registrations first checkoutDirectory.
	central := manager cacheDirectory / 'owner/repo'.
	head := manager commitFor: 'HEAD' in: checkout.
	manager
		gitRawAt: central
		args: {'update-ref'.
				'refs/heads/gt-images/image'.
				head}.
	self assert: request execute isSuccess not.
	request refreshTargets.
	extra := manager cacheDirectory parent / 'extra-worktree'.
	manager
		gitRawAt: central
		args: {'worktree'.
				'add'.
				'--detach'.
				extra fullName.
				head}.
	self assert: request execute isSuccess not.
	self
		assert: (manager gitTextAt: checkout args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/main'.
	self assert: extra exists.
	request refreshTargets.
	manager gitRawAt: central args: #('config' 'custom.reviewed' 'changed').
	self assert: request execute isSuccess not.
	^ request.
]

{ #category : #'examples - contextual attach' }
GtGitImageWorktreesExamples >> contextualAttachRejectsRetargeting [
	<gtExample>
	| request manager originalCache originalImage other |
	request := self contextualAttachFixture.
	manager := request manager.
	originalCache := request cachePath copy.
	originalImage := request imagePath copy.
	other := manager cacheDirectory parent / 'other-image'.
	other ensureCreateDirectory.
	request imagePath: other fullName.
	self assert: request execute isSuccess not.
	request imagePath: originalImage.
	request cachePath: (manager cacheDirectory parent / 'other-cache') fullName.
	self assert: request execute isSuccess not.
	request cachePath: originalCache.
	manager defaultManifest: manager cacheDirectory parent / 'other.tsv'.
	self assert: request execute isSuccess not.
	self
		assert: (manager
				gitTextAt: manager registrations first checkoutDirectory
				args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/main'.
	^ request.
]

{ #category : #'examples - contextual attach' }
GtGitImageWorktreesExamples >> contextualAttachRejectsStateChangeWhileWaiting [
	<gtExample>
	| request manager checkout promise |
	request := self contextualAttachFixture.
	manager := request manager.
	checkout := manager registrations first checkoutDirectory.
	manager
		withCacheLockDo: [ promise := request startWithCompletion: [  ].
			self waitUntil: [ self attachWorkerWaitingFor: manager. ].
			manager gitRawAt: checkout args: #('symbolic-ref' 'HEAD' 'refs/heads/master'). ].
	promise wait.
	self assert: request result isSuccess not.
	self assert: request result completed isEmpty.
	self
		assert: ((request result failed first at: #value) messageText
				includesSubstring: 'state changed').
	self
		assert: (manager gitTextAt: checkout args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/master'.
	^ request.
]

{ #category : #'examples - contextual attach' }
GtGitImageWorktreesExamples >> contextualAttachRetainsPartialProgress [
	<gtExample>
	| manager image checkout old request result |
	manager := self twoRepositoryFixture.
	image := manager cacheDirectory parent / 'image'.
	self assert: (manager createIn: image bootstrap: true) isSuccess.
	checkout := image / 'gitreps/owner/two'.
	old := manager commitFor: 'HEAD' in: checkout.
	self
		commitFile: 'second.txt'
		contents: 'keep second history'
		in: checkout.
	manager
		gitRawAt: manager cacheDirectory / 'owner/two'
		args: {'update-ref'.
				'refs/heads/gt-images/image'.
				old}.
	request := (manager workspaceIn: image) operationRequestFor: #attach.
	self
		assert: (request targets second sixth includesSubstring: 'different commit').
	result := request execute.
	self assert: result isPartial.
	self assert: result completed notEmpty.
	self assert: result failed size equals: 1.
	self
		assert: (manager gitTextAt: image / 'gitreps/owner/one' args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/gt-images/image'.
	self
		assert: (manager gitTextAt: checkout args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/main'.
	self assert: (checkout / 'second.txt') contents equals: 'keep second history'.
	self assert: manager operationResults first == result.
	^ result.
]

{ #category : #'examples - contextual attach' }
GtGitImageWorktreesExamples >> contextualAttachSnapshotIndependence [
	<gtExample>
	| request manager checkout rows copy |
	request := self contextualAttachFixture.
	manager := request manager.
	checkout := manager registrations first checkoutDirectory.
	copy := request copyForExecution.
	rows := request targets.
	rows first first at: 1 put: $X.
	rows first second at: 1 put: $X.
	rows first at: 4 put: 'refs/heads/unreviewed'.
	self assert: request targets first first equals: 'owner/repo'.
	self assert: copy targets first first equals: 'owner/repo'.
	request cachePath at: 1 put: $X.
	request imagePath: 'unreviewed'.
	request manifestPath: 'unreviewed'.
	self assert: copy evaluate isSuccess.
	self
		assert: (manager gitTextAt: checkout args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/gt-images/image'.
	^ copy.
]

{ #category : #'examples - contextual attach' }
GtGitImageWorktreesExamples >> contextualAttachTagPinClearsIntegrationSetting [
	<gtExample>
	| fixture manager central checkout request key head |
	fixture := self integrationFixtureForRef: 'refs/tags/v1'.
	manager := self managerForResult: fixture.
	central := manager cacheDirectory / 'owner/repo'.
	checkout := fixture workspace gitrepsDirectory / 'owner/repo'.
	key := 'branch.gt-images/image.gtIntegrationRef'.
	manager
		gitRawAt: central
		args: {'config'.
				'--local'.
				key.
				'refs/remotes/origin/previous'}.
	request := (manager workspaceIn: fixture workspace directory)
			operationRequestFor: #attach.
	self assert: request targets first fifth equals: 'refs/tags/v1'.
	self
		assert: (request targets first at: 9)
		equals: 'Clear explicit integration setting'.
	self
		assert: (request targets first sixth
				includesSubstring: 'Clear explicit integration setting; skip already attached').
	self
		assert: (manager
				gitTextAt: central
				args: {'config'.
						'--get'.
						key})
		equals: 'refs/remotes/origin/previous'.
	self assert: request execute isSuccess.
	self
		assert: (manager
				gitSucceedsAt: central
				args: {'config'.
						'--get'.
						key}) not.
	head := manager commitFor: 'HEAD' in: checkout.
	manager
		gitRawAt: checkout
		args: {'update-ref'.
				'--no-deref'.
				'HEAD'.
				head}.
	manager
		gitRawAt: central
		args: {'config'.
				'--local'.
				key.
				'refs/remotes/origin/previous'}.
	request := (manager workspaceIn: fixture workspace directory)
			operationRequestFor: #attach.
	self assert: request targets first third equals: ''.
	self
		assert: (request targets first at: 9)
		equals: 'Clear explicit integration setting'.
	self
		assert: (request targets first sixth
				includesSubstring: 'Clear explicit integration setting; attach HEAD').
	self assert: request execute isSuccess.
	self
		assert: (manager
				gitSucceedsAt: central
				args: {'config'.
						'--get'.
						key}) not.
	self assert: (manager commitFor: 'HEAD' in: checkout) equals: head.
	self assert: (checkout / 'sample.txt') contents equals: 'first' , String lf.
	^ request.
]

{ #category : #'examples - contextual attach' }
GtGitImageWorktreesExamples >> contextualAttachUnavailableConfiguration [
	<gtExample>
	| request manager workspace original form |
	request := self contextualAttachFixture.
	manager := request manager.
	workspace := manager workspaces first.
	original := manager defaultManifest.
	manager defaultManifest: manager cacheDirectory parent / 'missing-manifest.tsv'.
	request := workspace operationRequestFor: #attach.
	self assert: request unavailableReason notNil.
	self assert: request targets isEmpty.
	form := (request gtMagritteFor: GtPhlowView empty) asElement.
	self assert: request execute isSuccess not.
	manager defaultManifest: original.
	request manifestPath: original fullName.
	request refreshTargets.
	self assert: request unavailableReason isNil.
	self assert: request execute isSuccess.
	^ {request.
		form}.
]

{ #category : #'examples - contextual pull' }
GtGitImageWorktreesExamples >> contextualBranchMenuConfiguresUnresolvedPull [
	<gtExample>
	| fixture manager branch host menu spawned request before scripter |
	fixture := self contextualPullBatchFixture.
	manager := fixture manager.
	branch := manager branches first.
	manager
		gitRawAt: manager cacheDirectory / 'owner/one'
		args: #('config' 'branch.gt-images/image.gtIntegrationRef' 'refs/remotes/upstream/invalid').
	before := manager registrations collect: #head.
	host := BrButton new.
	spawned := OrderedCollection new.
	host when: GtPhlowObjectToSpawn do: [ :event | spawned add: event. ].
	menu := (manager gtWorktreesFor: GtPhlowView empty)
			contextMenuItemsStencilFromActions
			value: host
			value: branch
			value: 1.
	self assert: menu itemsCount equals: 3.
	menu items first action
		value: host
		value: nil
		value: nil.
	self assert: spawned size equals: 1.
	request := spawned first tool object.
	self assert: request class equals: GtGitImageWorktreePullOperation.
	self assert: request sourceContext == branch.
	self assert: request isReady not.
	self assert: request isRunning not.
	self assert: request promise isNil.
	self assert: request result isNil.
	self assert: manager operationResults isEmpty.
	self
		assert: (request targets count: [ :target | target unavailableReason notNil. ])
		equals: 1.
	self assert: (manager registrations collect: #head) equals: before.
	scripter := BlScripter new.
	scripter
		model: request;
		element: (request gtMagritteFor: GtPhlowView empty) asElement.
	scripter pulse.
	^ {menu.
		request.
		scripter}.
]

{ #category : #'examples - contextual pull' }
GtGitImageWorktreesExamples >> contextualBranchMenuStartsReadyPull [
	<gtExample>
	| fixture manager branch host menu spawned changes scripter upstream outcome promise |
	fixture := self contextualPullBatchFixture.
	manager := fixture manager.
	branch := manager branches first.
	self
		commitFile: 'branch-menu.txt'
		contents: 'pulled directly from branch menu'
		in: manager cacheDirectory parent / 'origin'.
	upstream := manager
			commitFor: 'HEAD'
			in: manager cacheDirectory parent / 'origin'.
	host := BrButton new.
	spawned := OrderedCollection new.
	changes := OrderedCollection new.
	host when: GtPhlowObjectToSpawn do: [ :event | spawned add: event. ].
	manager announcer
		when: GtGitImageWorktreesChanged
		do: [ :event | changes add: event. ]
		for: changes.
	scripter := BlScripter new.
	scripter
		model: branch;
		element: host.
	menu := (manager gtWorktreesFor: GtPhlowView empty)
			contextMenuItemsStencilFromActions
			value: host
			value: branch
			value: 1.
	self assert: menu itemsCount equals: 3.
	manager
		withCacheLockDo: [ promise := menu items first action
					value: host
					value: nil
					value: nil.
			self assert: spawned isEmpty.
			self assert: manager operationResults isEmpty. ].
	promise wait.
	outcome := manager operationResults first.
	self assert: outcome isSuccess.
	self assert: outcome outcomes size equals: 3.
	self
		assert: (outcome outcomes allSatisfy: [ :each | each second = #completed. ]).
	outcome outcomes
		do: [ :each | 
			self
				assert: (manager commitFor: 'HEAD' in: each first registration checkoutDirectory)
				equals: upstream.
			self
				assert: (each first registration checkoutDirectory / 'branch-menu.txt') contents
				equals: 'pulled directly from branch menu'. ].
	self
		waitUntil: [ scripter pulse.
			spawned notEmpty. ].
	self assert: spawned first tool object == outcome.
	self assert: changes size equals: 1.
	manager announcer unsubscribe: changes.
	^ {menu.
		outcome.
		scripter}.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualBranchRemovalDirtyGuard [
	<gtExample>
	| created manager registration request result |
	created := self integrationFixture.
	manager := self managerForResult: created.
	registration := manager registrations first.
	registration checkoutDirectory / 'keep-dirty.txt'
		writeStreamDo: [ :stream | stream nextPutAll: 'keep until forced'. ].
	request := manager branches first operationRequestFor: #removeBranch.
	result := request execute.
	self assert: result isSuccess not.
	self assert: result completed isEmpty.
	self
		assert: (registration checkoutDirectory / 'keep-dirty.txt') contents
		equals: 'keep until forced'.
	self assert: manager operationResults first == result.
	request := manager branches first operationRequestFor: #removeBranch.
	request force: true.
	result := request execute.
	self assert: result isSuccess.
	self assert: registration checkoutDirectory exists not.
	self
		assert: (manager
				commitFor: 'refs/heads/gt-images/image'
				in: registration centralDirectory) notNil.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualBranchRemovalEmptyAndRetargeted [
	<gtExample>
	| request manager before result |
	request := self contextualBranchRemovalFixture.
	manager := request manager.
	before := manager registrations collect: #head.
	request targets do: [ :each | each selected: false. ].
	result := request execute.
	self assert: result isSuccess not.
	self assert: result completed isEmpty.
	request targets first selected: true.
	request branch: 'another-branch'.
	result := request execute.
	self assert: result isSuccess not.
	self assert: (manager registrations collect: #head) equals: before.
	self assert: (manager registrations allSatisfy: #exists).
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualBranchRemovalFixture [
	<gtExample>
	| created manager registration extra request |
	created := self attachedTwoRepositoryFixture.
	manager := self managerForResult: created.
	registration := manager registrations first.
	extra := manager cacheDirectory parent / 'extra/linked'.
	extra parent ensureCreateDirectory.
	manager
		gitRawAt: registration centralDirectory
		args: {'worktree'.
				'add'.
				'--force'.
				extra fullName.
				'gt-images/image'}.
	request := manager branches first operationRequestFor: #removeBranch.
	self assert: request targets size equals: 2.
	self assert: request targets first registrations size equals: 2.
	self assert: request branch equals: 'gt-images/image'.
	self assert: request force not.
	self assert: request deleteBranches not.
	^ request.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualBranchRemovalForeignIsUnavailable [
	<gtExample>
	| foreign manager request target result |
	foreign := self foreignCheckout.
	manager := foreign manager.
	request := (manager branches detect: [ :each | each branch = foreign branch. ])
			operationRequestFor: #removeBranch.
	target := request targets
			detect: [ :each | each repositoryPath = foreign repositoryPath. ].
	self assert: target selected not.
	self assert: target unavailableReason notNil.
	request targets do: [ :each | each selected: false. ].
	target selected: true.
	request
		force: true;
		deleteBranches: true.
	result := request execute.
	self assert: result isSuccess not.
	self assert: result completed isEmpty.
	self assert: foreign checkoutDirectory exists.
	self assert: foreign isOwnedCheckout not.
	^ request.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualBranchRemovalMenusOnlyConfirm [
	<gtExample>
	| fixture manager branch host spawned menu request scripter |
	fixture := self contextualBranchRemovalFixture.
	manager := fixture manager.
	branch := manager branches first.
	host := BrButton new.
	spawned := OrderedCollection new.
	host when: GtPhlowObjectToSpawn do: [ :event | spawned add: event. ].
	menu := (manager gtWorktreesFor: GtPhlowView empty)
			contextMenuItemsStencilFromActions
			value: host
			value: branch
			value: 1.
	self assert: menu itemsCount equals: 3.
	menu items last action
		value: host
		value: nil
		value: nil.
	(branch gtActionRemoveBranchFor: GtPhlowAction new) performActionOn: host.
	self assert: spawned size equals: 2.
	spawned
		do: [ :event | 
			self
				assert: event tool object class
				equals: GtGitImageWorktreeRemoveBranchOperation.
			self assert: event tool object promise isNil. ].
	request := spawned first tool object.
	self assert: manager registrations size equals: 3.
	self assert: manager operationResults isEmpty.
	self
		assert: (request gtTargetsFor: GtPhlowView empty) itemsProviderComputation value size
		equals: 3.
	scripter := BlScripter new
			model: request;
			element: (request gtMagritteFor: GtPhlowView empty) asElement;
			yourself.
	scripter pulseUntilReady.
	^ {request.
		scripter.
		menu}.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualBranchRemovalMissingAndDeletion [
	<gtExample>
	| request manager missing branch scripter form memento |
	request := self contextualBranchRemovalFixture.
	manager := request manager.
	missing := request targets first registrations first checkoutDirectory fullName
			asFileReference.
	missing moveTo: manager cacheDirectory parent / 'displaced-checkout'.
	request := manager branches first operationRequestFor: #removeBranch.
	self assert: request targets first selected.
	self assert: (request targets first pathsText includesSubstring: '(missing)').
	branch := manager branches first.
	form := request contextualFormElement.
	memento := (form
			allChildrenBreadthFirstSelect: [ :each | each userData includesKey: GtMagritteViewModel gtMementoSymbol. ])
			first userData at: GtMagritteViewModel gtMementoSymbol.
	memento write: true using: request deleteBranchesDescription.
	scripter := BlScripter new
			model: request;
			element: form;
			yourself.
	scripter
		clickStep: [ :step | 
			step
				// (GtMagritteActionElementId new description: request magritteAcceptAction). ].
	self waitUntil: [ request promise notNil. ].
	request promise wait.
	scripter pulseUntilReady.
	self assert: request result isSuccess.
	self assert: branch currentRegistrations isEmpty.
	self assert: manager registrations isEmpty.
	request targets
		do: [ :each | 
			self
				assert: (manager commitFor: 'refs/heads/gt-images/image' in: each centralDirectory)
						isNil. ].
	self assert: manager operationResults first == request result.
	^ scripter.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualBranchRemovalMissingKeepsBranch [
	<gtExample>
	| fixture manager registration request selected other result |
	fixture := self contextualBranchRemovalFixture.
	manager := fixture manager.
	registration := fixture targets first registrations first.
	registration checkoutDirectory fullName asFileReference
		moveTo: manager cacheDirectory parent / 'missing-plain'.
	request := manager branches first operationRequestFor: #removeBranch.
	selected := request targets first.
	other := request targets second.
	other selected: false.
	self assert: selected selected.
	result := request execute.
	self assert: result isSuccess.
	self
		assert: (manager commitFor: 'refs/heads/gt-images/image' in: selected centralDirectory)
		equals: selected reviewedTip.
	self assert: (other registrations allSatisfy: #exists).
	self assert: manager operationResults first == result.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualBranchRemovalRejectsAddedRegistration [
	<gtExample>
	| request manager target extra result |
	request := self contextualBranchRemovalFixture.
	manager := request manager.
	target := request targets second.
	extra := manager cacheDirectory parent / 'added-after-review'.
	manager
		gitRawAt: target centralDirectory
		args: {'worktree'.
				'add'.
				'--force'.
				extra fullName.
				'gt-images/image'}.
	request
		force: true;
		deleteBranches: true.
	result := request execute.
	self assert: result isSuccess not.
	self assert: result completed isEmpty.
	self assert: extra exists.
	self assert: (manager registrations allSatisfy: #exists).
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualBranchRemovalRejectsMissingReappearance [
	<gtExample>
	| fixture manager registration checkout displaced request promise |
	fixture := self contextualBranchRemovalFixture.
	manager := fixture manager.
	registration := manager registrations first.
	checkout := registration checkoutDirectory fullName asFileReference.
	displaced := manager cacheDirectory parent / 'displaced-before-plan'.
	checkout fullName asFileReference moveTo: displaced.
	request := manager branches first operationRequestFor: #removeBranch.
	manager
		withCacheLockDo: [ promise := request startWithCompletion: [  ].
			self waitUntil: [ request isRunning. ].
			displaced moveTo: checkout. ].
	promise wait.
	self assert: request result isSuccess not.
	self assert: request result completed isEmpty.
	self assert: checkout exists.
	self assert: (manager registrations allSatisfy: #exists).
	^ request.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualBranchRemovalRejectsRewrittenScopeAfterScheduling [
	<gtExample>
	^ self branchRemovalRejectsRewrittenScopeAfterScheduling: true.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualBranchRemovalRejectsRewrittenScopeBeforeScheduling [
	<gtExample>
	^ self branchRemovalRejectsRewrittenScopeAfterScheduling: false.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualBranchRemovalRejectsTipChange [
	<gtExample>
	| created manager registration old request result |
	created := self integrationFixture.
	manager := self managerForResult: created.
	registration := manager registrations first.
	old := registration head.
	self
		commitFile: 'tip.txt'
		contents: 'new tip before review'
		in: registration checkoutDirectory.
	request := manager branches first operationRequestFor: #removeBranch.
	manager
		gitRawAt: registration centralDirectory
		args: {'update-ref'.
				'refs/heads/gt-images/image'.
				old}.
	result := request execute.
	self assert: result isSuccess not.
	self assert: result completed isEmpty.
	self assert: (manager registrations allSatisfy: #exists).
	self assert: manager operationResults first == result.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualBranchRemovalRetainsPartialProgress [
	<gtExample>
	| request manager locked result |
	request := self contextualBranchRemovalFixture.
	manager := request manager.
	locked := request targets first registrations first.
	manager
		gitRawAt: locked centralDirectory
		args: {'worktree'.
				'lock'.
				locked checkoutDirectory fullName}.
	request := manager branches first operationRequestFor: #removeBranch.
	result := request execute.
	self assert: result isPartial.
	self assert: result completed notEmpty.
	self assert: result failed notEmpty.
	self assert: locked checkoutDirectory exists.
	self assert: manager operationResults first == result.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualBranchRemovalSelectedScope [
	<gtExample>
	| request manager selected other first second |
	request := self contextualBranchRemovalFixture.
	manager := request manager.
	selected := request targets first.
	other := request targets second.
	other selected: false.
	manager
		withCacheLockDo: [ first := request startWithCompletion: [  ].
			self waitUntil: [ request isRunning. ].
			selected selected: false.
			request
				force: true;
				deleteBranches: true.
			second := request
					startWithCompletion: [ self error: 'Duplicate completion'. ].
			self assert: first == second. ].
	first wait.
	self assert: request result isSuccess.
	self
		assert: (selected registrations
				allSatisfy: [ :each | each checkoutDirectory exists not. ]).
	self assert: (other registrations allSatisfy: #exists).
	self
		assert: (manager commitFor: 'refs/heads/gt-images/image' in: selected centralDirectory)
		equals: selected reviewedTip.
	self assert: manager operationResults first == request result.
	^ request.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualBranchRemovalSnapshotIndependence [
	<gtExample>
	| request target execution copied before exposed rows registrations left right auth |
	request := self contextualBranchRemovalFixture.
	target := request targets first.
	execution := request copyForExecution.
	copied := execution targets first.
	left := target instVarNamed: 'reviewedState'.
	right := copied instVarNamed: 'reviewedState'.
	auth := request instVarNamed: 'reviewedTargets'.
	self assert: auth first third ~~ left.
	self
		assert: (execution instVarNamed: 'reviewedTargets') first third ~~ auth first third.
	self assert: left ~~ right.
	self assert: left first ~~ right first.
	self assert: left first first ~~ right first first.
	self assert: left first last ~~ right first last.
	self assert: (left first last at: 'HEAD') ~~ (right first last at: 'HEAD').
	self
		assert: (target instVarNamed: 'centralDirectory')
				~~ (copied instVarNamed: 'centralDirectory').
	self
		assert: (target instVarNamed: 'registrations') first attributes
				~~ (copied instVarNamed: 'registrations') first attributes.
	before := target identity.
	exposed := target identity.
	exposed third first first at: 1 put: $X.
	(exposed third first last at: 'HEAD') at: 1 put: $X.
	rows := target pathRows.
	rows first second at: 1 put: 'unreviewed path'.
	registrations := target registrations.
	registrations first attributes at: 'HEAD' put: 'unreviewed head'.
	registrations first checkoutDirectory: '/unreviewed/path' asFileReference.
	self assert: target identity equals: before.
	self assert: copied identity equals: before.
	self assert: copied selected.
	target selected: false.
	self assert: copied selected.
	self assert: target selected not.
	^ execution.
]

{ #category : #'examples - contextual operations' }
GtGitImageWorktreesExamples >> contextualConfigurationForm [
	<gtExample>
	| created manager request before scripter expander memento descriptions |
	created := self createdAttached.
	manager := self managerForResult: created.
	before := self integrationCheckoutSnapshotFor: created.
	request := manager registrations first operationRequestFor: #recreate.
	scripter := BlScripter new.
	scripter
		model: request;
		element: (request gtMagritteFor: GtPhlowView empty) asElement.
	expander := (scripter element
			allChildrenBreadthFirstSelect: [ :each | each isKindOf: BrExpander. ]) first.
	self assert: expander isCollapsed.
	memento := scripter element userData at: GtMagritteViewModel gtMementoSymbol.
	descriptions := request magritteDescription.
	memento
		write: 'inherited/cache/override'
		using: (descriptions detect: [ :each | each accessor selector = #cachePath. ]).
	expander expand.
	scripter pulse.
	memento commit.
	self assert: request cachePath equals: 'inherited/cache/override'.
	self assert: manager cacheDirectoryPath ~= request cachePath.
	self assert: (self integrationCheckoutSnapshotFor: created) equals: before.
	self assert: request result isNil.
	self assert: manager operationResults isEmpty.
	^ scripter.
]

{ #category : #'examples - contextual operations' }
GtGitImageWorktreesExamples >> contextualConfigurationProvenance [
	<gtExample>
	| manager registration request |
	manager := self autoConfigurationDiscoversCache.
	registration := manager registrations first.
	request := registration operationRequestFor: #recreate.
	self assert: request manager == manager.
	self
		assert: (request sourceContext manager configurationEvidence
				includes: #cacheOrigin -> #worktrees).
	self assert: request manifestPath equals: manager defaultManifestPath.
	^ request.
]

{ #category : #'examples - contextual operations' }
GtGitImageWorktreesExamples >> contextualConfiguredManager [
	<gtExample>
	| manager request configured result workspace |
	manager := self autoConfigurationDiscoversCache.
	request := manager registrations first operationRequestFor: #recreate.
	configured := request configuredManager.
	self assert: configured ~~ manager.
	self
		assert: configured configurationEvidence
		equals: manager configurationEvidence.
	request
		cachePath: (manager cacheDirectory parent / 'other-cache') ensureCreateDirectory fullName.
	configured := request configuredManager.
	self
		assert: (configured configurationEvidence includes: #cacheOrigin -> #explicit).
	self
		assert: (configured configurationEvidence includes: #manifestOrigin -> #convention).
	workspace := GtGitImageWorkspace new
			manager: configured;
			directory: manager cacheDirectory parent / 'image';
			worktrees: #();
			yourself.
	result := GtGitImageWorktreeOperationResult new
			workspace: workspace;
			yourself.
	manager rememberOperationResult: result.
	self assert: workspace manager == configured.
	self assert: configured operationResults first == result.
	self assert: manager operationResults first == result.
	self assert: workspace currentWorktrees isEmpty.
	^ request.
]

{ #category : #'examples - contextual create' }
GtGitImageWorktreesExamples >> contextualCreateDuplicateDestination [
	<gtExample>
	| request manager image firstHead |
	request := self contextualCreateFixture.
	manager := request manager.
	image := manager cacheDirectory parent / 'image'.
	request imagePath: image fullName.
	self assert: request execute isSuccess.
	firstHead := manager commitFor: 'HEAD' in: image / 'gitreps/owner/repo'.
	request := manager operationRequestFor: #create.
	request imagePath: image fullName.
	self assert: request execute isSuccess.
	self assert: manager registrations size equals: 1.
	self assert: manager workspaces size equals: 1.
	self
		assert: (manager commitFor: 'HEAD' in: image / 'gitreps/owner/repo')
		equals: firstHead.
	self assert: manager operationResults size equals: 2.
	^ request.
]

{ #category : #'examples - contextual create' }
GtGitImageWorktreesExamples >> contextualCreateFixture [
	<gtExample>
	^ self lifecycleFixture operationRequestFor: #create.
]

{ #category : #'examples - contextual create' }
GtGitImageWorktreesExamples >> contextualCreateForceRequiresConfirmation [
	<gtExample>
	| fixture manager checkout request status form memento descriptions scripter |
	fixture := self createdBootstrap.
	manager := self managerForResult: fixture.
	checkout := fixture workspace gitrepsDirectory / 'owner/repo'.
	checkout / 'sample.txt'
		writeStreamDo: [ :stream | 
			stream
				truncate;
				nextPutAll: 'staged fixture edits'. ].
	manager gitRawAt: checkout args: #('add' '--' 'sample.txt').
	checkout / 'sample.txt'
		writeStreamDo: [ :stream | 
			stream
				truncate;
				nextPutAll: 'unstaged fixture edits'. ].
	checkout / 'untracked.txt'
		writeStreamDo: [ :stream | stream nextPutAll: 'untracked fixture edits'. ].
	status := manager gitRawAt: checkout args: #('status' '--porcelain=v1' '-z').
	request := manager operationRequestFor: #create.
	request imagePath: fixture workspace directory fullName.
	self assert: request force not.
	self assert: request execute isSuccess not.
	self
		assert: (manager gitRawAt: checkout args: #('status' '--porcelain=v1' '-z'))
		equals: status.
	form := (request gtMagritteFor: GtPhlowView empty) asElement.
	memento := form userData at: GtMagritteViewModel gtMementoSymbol.
	descriptions := request magritteDescription.
	memento
		write: true
		using: (descriptions detect: [ :each | each accessor selector = #force. ]).
	memento
		write: true
		using: (descriptions detect: [ :each | each accessor selector = #bootstrap. ]).
	self assert: request force not.
	self assert: request bootstrap not.
	self
		assert: (manager gitRawAt: checkout args: #('status' '--porcelain=v1' '-z'))
		equals: status.
	scripter := BlScripter new
			model: request;
			element: form;
			yourself.
	scripter
		clickStep: [ :step | 
			step
				// (GtMagritteActionElementId new description: request magritteAcceptAction). ].
	self waitUntil: [ request promise notNil. ].
	request promise wait.
	self assert: request result isSuccess.
	self assert: request force.
	self assert: request bootstrap.
	self assert: (checkout / 'sample.txt') contents equals: 'first' , String lf.
	self assert: (checkout / 'untracked.txt') exists not.
	self
		assert: (manager gitTextAt: checkout args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/main'.
	self assert: manager operationResults size equals: 2.
	^ scripter.
]

{ #category : #'examples - contextual create' }
GtGitImageWorktreesExamples >> contextualCreateFromRenderedConfirmation [
	<gtExample>
	| request manager image other form memento description scripter first second |
	request := self contextualCreateFixture.
	manager := request manager.
	image := manager cacheDirectory parent / 'chosen-image'.
	other := manager cacheDirectory parent / 'unreviewed-after-scheduling'.
	form := (request gtMagritteFor: GtPhlowView empty) asElement.
	memento := form userData at: GtMagritteViewModel gtMementoSymbol.
	description := request magritteDescription
			detect: [ :each | each accessor selector = #imagePath. ].
	memento write: image fullName using: description.
	self assert: request imagePath equals: ''.
	scripter := BlScripter new
			model: request;
			element: form;
			yourself.
	manager
		withCacheLockDo: [ scripter
				clickStep: [ :step | 
					step
						// (GtMagritteActionElementId new description: request magritteAcceptAction). ].
			self waitUntil: [ request promise notNil. ].
			first := request promise.
			request
				imagePath: other fullName;
				bootstrap: true;
				force: true.
			request manifestPath at: 1 put: $X.
			second := request
					startWithCompletion: [ self error: 'Duplicate completion'. ].
			self assert: first == second. ].
	first wait.
	scripter pulseUntilReady.
	self assert: request result isSuccess.
	self assert: request result operation equals: #create.
	self assert: request result workspace directory equals: image.
	self assert: other exists not.
	self
		assert: (manager gitTextAt: image / 'gitreps/owner/repo' args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/gt-images/chosen-image'.
	self
		assert: (image / 'gitreps/owner/repo/sample.txt') contents
		equals: 'first' , String lf.
	self assert: manager registrations size equals: 1.
	self assert: manager operationResults first == request result.
	^ scripter.
]

{ #category : #'examples - contextual create' }
GtGitImageWorktreesExamples >> contextualCreateRefreshesInitiallyEmptyViews [
	<gtExample>
	| request manager roots pane lists scripter image |
	request := self contextualCreateFixture.
	manager := request manager.
	self assert: manager cacheDirectory exists not.
	roots := {(manager gtWorktreesFor: GtPhlowView empty) asElement.
			(manager gtImagesFor: GtPhlowView empty) asElement.
			(manager gtDetachedWorktreesFor: GtPhlowView empty) asElement.
			(manager gtResultsFor: GtPhlowView empty) asElement}.
	pane := BrVerticalPane new
			matchParent;
			yourself.
	roots
		do: [ :each | 
			each height: 100.
			pane addChild: each. ].
	scripter := BlScripter new
			model: request;
			element: pane;
			yourself.
	scripter pulseUntilReady.
	lists := roots
			collect: [ :each | 
				(each isKindOf: BrUngroupedList)
					ifTrue: [ each. ]
					ifFalse: [ (each
							allChildrenBreadthFirstSelect: [ :child | child isKindOf: BrUngroupedList. ])
							first. ]. ].
	self assert: (lists allSatisfy: [ :each | each items isEmpty. ]).
	self assert: manager cacheDirectory exists not.
	image := manager cacheDirectory parent / 'image'.
	request imagePath: image fullName.
	request startWithCompletion: [  ].
	request promise wait.
	self assert: request result isSuccess.
	scripter pulseUntilReady.
	self
		assert: lists first items first branch
		equals: 'refs/heads/gt-images/image'.
	self assert: lists second items first directory equals: image.
	self assert: lists second items first worktrees size equals: 1.
	self assert: lists third items isEmpty.
	self assert: lists fourth items first == request result.
	self assert: manager operationResults first == request result.
	^ {request.
		scripter.
		lists}.
]

{ #category : #'examples - contextual create' }
GtGitImageWorktreesExamples >> contextualCreateRequiresExplicitDestination [
	<gtExample>
	| request manager result image |
	request := self contextualCreateFixture.
	manager := request manager.
	result := request execute.
	self assert: result isSuccess not.
	self assert: (result failed first at: #phase) equals: #configuration.
	self assert: manager cacheDirectory exists not.
	image := manager cacheDirectory parent / 'will-not-be-created'.
	request
		imagePath: image fullName;
		manifestPath: (manager cacheDirectory parent / 'missing-manifest.tsv') fullName.
	result := request execute.
	self assert: result isSuccess not.
	self assert: result completed isEmpty.
	self assert: image exists not.
	self assert: manager cacheDirectory exists not.
	^ request.
]

{ #category : #'examples - contextual create' }
GtGitImageWorktreesExamples >> contextualCreateRetainsPartialProgress [
	<gtExample>
	| manager origin image request result |
	manager := self twoRepositoryFixture.
	origin := (manager cacheDirectory parent / 'origin') fullName.
	self
		writeManifestFor: manager
		rows: {{'owner/one'.
					origin.
					'refs/remotes/origin/main'}.
				{'owner/two'.
					(manager cacheDirectory parent / 'missing-origin') fullName.
					'refs/remotes/origin/main'}}.
	image := manager cacheDirectory parent / 'image'.
	request := manager operationRequestFor: #create.
	request imagePath: image fullName.
	result := request execute.
	self assert: result isPartial.
	self assert: result completed notEmpty.
	self assert: result failed notEmpty.
	self
		assert: (image / 'gitreps/owner/one/sample.txt') contents
		equals: 'first' , String lf.
	self
		assert: (manager gitTextAt: image / 'gitreps/owner/one' args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/main'.
	self assert: (image / 'gitreps/owner/two') exists not.
	self assert: result workspace worktrees size equals: 1.
	self assert: manager operationResults first == result.
	^ result.
]

{ #category : #'examples - contextual create' }
GtGitImageWorktreesExamples >> contextualCreateRevalidatesDirtyCheckoutAfterWaiting [
	<gtExample>
	| fixture request manager checkout promise status |
	fixture := self createdBootstrap.
	manager := self managerForResult: fixture.
	checkout := fixture workspace gitrepsDirectory / 'owner/repo'.
	request := manager operationRequestFor: #create.
	request
		imagePath: fixture workspace directory fullName;
		bootstrap: true.
	manager
		withCacheLockDo: [ promise := request startWithCompletion: [  ].
			self waitUntil: [ self attachWorkerWaitingFor: manager. ].
			checkout / 'sample.txt'
				writeStreamDo: [ :stream | 
					stream
						truncate;
						nextPutAll: 'edits while waiting must remain'. ].
			status := manager gitRawAt: checkout args: #('status' '--porcelain=v1' '-z'). ].
	promise wait.
	self assert: request result isSuccess not.
	self
		assert: (request result failed anySatisfy: [ :record | (record at: #phase) = #prepare. ]).
	self
		assert: (request result completed
				noneSatisfy: [ :record | #(#prepare #attach) includes: (record at: #phase). ]).
	self
		assert: (manager gitRawAt: checkout args: #('status' '--porcelain=v1' '-z'))
		equals: status.
	self
		assert: (checkout / 'sample.txt') contents
		equals: 'edits while waiting must remain'.
	self
		assert: (manager gitTextAt: checkout args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/main'.
	self assert: manager operationResults first == request result.
	^ request.
]

{ #category : #'examples - contextual create' }
GtGitImageWorktreesExamples >> contextualCreateStagedConfiguration [
	<gtExample>
	| request manager image cache manifest form memento descriptions scripter |
	request := self contextualCreateFixture.
	manager := request manager.
	image := manager cacheDirectory parent / 'configured-image'.
	cache := manager cacheDirectory parent / 'configured-cache'.
	manifest := manager cacheDirectory parent / 'configured-manifest.tsv'.
	manifest
		writeStreamDo: [ :stream | 
			stream
				nextPutAll: (String tab
						join: {'selected/repository'.
								(manager cacheDirectory parent / 'origin') fullName.
								'refs/remotes/origin/main'});
				lf. ].
	form := (request gtMagritteFor: GtPhlowView empty) asElement.
	memento := form userData at: GtMagritteViewModel gtMementoSymbol.
	descriptions := request magritteDescription.
	memento
		write: image fullName
		using: (descriptions detect: [ :each | each accessor selector = #imagePath. ]).
	memento
		write: ''
		using: (descriptions detect: [ :each | each accessor selector = #cachePath. ]).
	scripter := BlScripter new
			model: request;
			element: form;
			yourself.
	scripter pulseUntilReady.
	scripter
		clickStep: [ :step | 
			step
				// (GtMagritteActionElementId new description: request magritteAcceptAction). ].
	self assert: request promise isNil.
	self assert: request cachePath equals: manager cacheDirectoryPath.
	self
		assert: (memento
				readUsing: (descriptions detect: [ :each | each accessor selector = #cachePath. ]))
		equals: ''.
	self assert: request promise isNil.
	self assert: image exists not.
	self assert: cache exists not.
	memento
		write: cache fullName
		using: (descriptions detect: [ :each | each accessor selector = #cachePath. ]).
	memento
		write: manifest fullName
		using: (descriptions detect: [ :each | each accessor selector = #manifestPath. ]).
	memento
		write: true
		using: (descriptions detect: [ :each | each accessor selector = #bootstrap. ]).
	self assert: request cachePath equals: manager cacheDirectoryPath.
	self assert: request manifestPath equals: manager defaultManifestPath.
	self assert: request bootstrap not.
	scripter pulseUntilReady.
	scripter
		clickStep: [ :step | 
			step
				// (GtMagritteActionElementId new description: request magritteAcceptAction). ].
	self waitUntil: [ request promise notNil. ].
	request promise wait.
	self assert: request result isSuccess.
	self assert: (image / 'gitreps/selected/repository') exists.
	self assert: (image / 'gitreps/owner/repo') exists not.
	self assert: manager cacheDirectory exists not.
	self assert: request result workspace manager cacheDirectory equals: cache.
	self
		assert: (request result workspace manager
				gitTextAt: image / 'gitreps/selected/repository'
				args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/main'.
	self assert: manager operationResults first == request result.
	^ scripter.
]

{ #category : #'examples - contextual create' }
GtGitImageWorktreesExamples >> contextualCreateToolbarOnlyConfirms [
	<gtExample>
	| manager host spawned action request scripter |
	manager := self lifecycleFixture.
	host := BrButton new.
	spawned := OrderedCollection new.
	host when: GtPhlowObjectToSpawn do: [ :event | spawned add: event. ].
	action := manager gtActionCreateFor: GtPhlowAction new.
	action performActionOn: host.
	self assert: spawned size equals: 1.
	request := spawned first tool object.
	self assert: request class equals: GtGitImageWorktreeCreateOperation.
	self assert: request imagePath equals: ''.
	self assert: request cachePath equals: manager cacheDirectoryPath.
	self assert: request manifestPath equals: manager defaultManifestPath.
	self assert: request bootstrap not.
	self assert: request force not.
	self assert: request promise isNil.
	self assert: manager cacheDirectory exists not.
	scripter := BlScripter new
			model: request;
			element: (request gtMagritteFor: GtPhlowView empty) asElement;
			yourself.
	scripter pulseUntilReady.
	self assert: request result isNil.
	self assert: manager cacheDirectory exists not.
	self assert: manager operationResults isEmpty.
	^ {request.
		scripter}.
]

{ #category : #'examples - contextual operations' }
GtGitImageWorktreesExamples >> contextualDiscovery [
	<gtExample>
	| manager |
	manager := self discovery.
	self
		assert: (manager registrations allSatisfy: [ :each | each manager == manager. ]).
	self
		assert: (manager branches allSatisfy: [ :each | each manager == manager. ]).
	self
		assert: (manager workspaces allSatisfy: [ :each | each manager == manager. ]).
	self
		assert: (manager
				workspaceIn: (manager registrations detect: #exists) workspaceDirectory parent)
				manager == manager.
	^ manager.
]

{ #category : #'examples - contextual generation' }
GtGitImageWorktreesExamples >> contextualGenerateEntryPoints [
	<gtExample>
	| created manager workspace host spawned menu requests before scripter |
	created := self integrationFixture.
	manager := self managerForResult: created.
	workspace := manager workspaces first.
	before := self integrationCheckoutSnapshotFor: created.
	host := BrButton new.
	spawned := OrderedCollection new.
	host when: GtPhlowObjectToSpawn do: [ :event | spawned add: event. ].
	(manager gtActionGenerateManifestFor: GtPhlowAction new) performActionOn: host.
	menu := (manager gtImagesFor: GtPhlowView empty)
			contextMenuItemsStencilFromActions
			value: host
			value: workspace
			value: 1.
	self assert: menu itemsCount equals: 4.
	menu items third action
		value: host
		value: nil
		value: nil.
	(workspace gtActionGenerateManifestFor: GtPhlowAction new)
		performActionOn: host.
	requests := spawned collect: [ :event | event tool object. ].
	self assert: requests size equals: 3.
	requests
		do: [ :request | 
			self assert: request class equals: GtGitImageWorktreeGenerateOperation.
			self assert: request promise isNil.
			self assert: request result isNil.
			self assert: request outputPath equals: ''.
			self assert: request fields equals: #(sourcePath outputPath basePath).
			self assert: request manager == manager. ].
	self assert: requests first sourcePath equals: ''.
	self assert: requests first basePath equals: ''.
	requests allButFirst
		do: [ :request | 
			self
				assert: request sourcePath
				equals: (workspace directory / 'gitreps') fullName.
			self assert: request basePath equals: manager defaultManifestPath. ].
	scripter := BlScripter new
			model: requests second;
			element: (requests second gtMagritteFor: GtPhlowView empty) asElement;
			yourself.
	scripter pulseUntilReady.
	self assert: (self integrationCheckoutSnapshotFor: created) equals: before.
	self assert: manager operationResults isEmpty.
	^ {manager.
		workspace.
		requests.
		scripter}.
]

{ #category : #'examples - contextual generation' }
GtGitImageWorktreesExamples >> contextualGenerateFailuresRetainOutput [
	<gtExample>
	| fixture manager output base directory before cases requests |
	fixture := self manifestGenerationFixture.
	manager := fixture at: #manager.
	output := fixture at: #output.
	output writeStreamDo: [ :stream | stream nextPutAll: 'retain output'. ].
	base := (fixture at: #root) / 'invalid-base.tsv'.
	base writeStreamDo: [ :stream | stream nextPutAll: 'invalid base'. ].
	directory := ((fixture at: #root) / 'output-directory') ensureCreateDirectory.
	directory / 'keep.txt'
		writeStreamDo: [ :stream | stream nextPutAll: 'keep directory'. ].
	before := self generationSourceSnapshotFor: fixture.
	cases := {{((fixture at: #root) / 'missing-source') fullName.
				output fullName.
				''}.
			{(fixture at: #source) fullName.
				output fullName.
				base fullName}.
			{(fixture at: #source) fullName.
				directory fullName.
				''}}.
	requests := cases
			collect: [ :paths | 
				| request |
				request := manager operationRequestFor: #generate.
				request
					sourcePath: paths first;
					outputPath: paths second;
					basePath: paths third.
				(request startWithCompletion: [  ]) wait.
				self assert: request result isSuccess not.
				self assert: manager operationResults first == request result.
				self assert: output contents equals: 'retain output'.
				self assert: (directory / 'keep.txt') contents equals: 'keep directory'.
				self assert: (self generationSourceSnapshotFor: fixture) equals: before.
				self assertNoGenerationStagingFor: output.
				self assertNoGenerationStagingFor: directory.
				request. ].
	self assert: manager operationResults size equals: 3.
	self assert: requests last result isPartial.
	self assert: (requests last result failed first at: #phase) equals: #publish.
	^ requests.
]

{ #category : #'examples - contextual generation' }
GtGitImageWorktreesExamples >> contextualGenerateFromImage [
	<gtExample>
	| created manager workspace request output baseContents before scripter |
	created := self integrationFixture.
	manager := self managerForResult: created.
	workspace := manager workspaces first.
	request := workspace operationRequestFor: #generate.
	output := manager cacheDirectory parent / 'image-generated.tsv'.
	request outputPath: output fullName.
	baseContents := manager defaultManifest contents.
	before := self integrationCheckoutSnapshotFor: created.
	scripter := BlScripter new
			model: request;
			element: (request gtMagritteFor: GtPhlowView empty) asElement;
			yourself.
	scripter pulseUntilReady.
	self assert: output exists not.
	scripter
		clickStep: [ :step | 
			step
				// (GtMagritteActionElementId new description: request magritteAcceptAction). ].
	self waitUntil: [ request promise notNil. ].
	request promise wait.
	scripter pulseUntilReady.
	self assert: request result isSuccess.
	self
		assert: (manager manifestEntriesFrom: output) size
		equals: workspace worktrees size.
	self
		assert: (manager manifestEntriesFrom: output) first repositoryPath
		equals: 'owner/repo'.
	self
		assert: (manager manifestEntriesFrom: output) first buildRef
		equals: (manager manifestEntriesFrom: manager defaultManifest) first buildRef.
	self assert: manager defaultManifest contents equals: baseContents.
	self assert: (self integrationCheckoutSnapshotFor: created) equals: before.
	self assert: manager operationResults first == request result.
	^ {request.
		scripter}.
]

{ #category : #'examples - contextual generation' }
GtGitImageWorktreesExamples >> contextualGenerateFromRenderedConfirmation [
	<gtExample>
	| fixture manager request output source checkout before form memento descriptions root list scripter pane updates spawned |
	fixture := self manifestGenerationFixture.
	manager := fixture at: #manager.
	source := fixture at: #source.
	checkout := fixture at: #checkout.
	output := fixture at: #output.
	output writeStreamDo: [ :stream | stream nextPutAll: 'old output'. ].
	checkout / 'sample.txt'
		writeStreamDo: [ :stream | stream nextPutAll: 'staged'. ].
	manager gitRawAt: checkout args: #('add' 'sample.txt').
	checkout / 'sample.txt'
		writeStreamDo: [ :stream | stream nextPutAll: 'unstaged'. ].
	checkout / 'untracked.txt'
		writeStreamDo: [ :stream | stream nextPutAll: 'untracked'. ].
	before := self generationSourceSnapshotFor: fixture.
	request := manager operationRequestFor: #generate.
	form := (request gtMagritteFor: GtPhlowView empty) asElement.
	root := (manager gtResultsFor: GtPhlowView empty) asElement.
	pane := BrVerticalPane new
			matchParent;
			addChild: (form
					height: 350;
					hMatchParent;
					yourself);
			addChild: (root height: 150);
			yourself.
	scripter := BlScripter new
			model: request;
			element: pane;
			yourself.
	scripter pulseUntilReady.
	scripter
		clickStep: [ :step | 
			step
				// (GtMagritteActionElementId new description: request magritteAcceptAction). ].
	self assert: request promise isNil.
	memento := form userData at: GtMagritteViewModel gtMementoSymbol.
	descriptions := request magritteDescription.
	memento
		write: source fullName
		using: (descriptions detect: [ :each | each accessor selector = #sourcePath. ]).
	memento
		write: output fullName
		using: (descriptions detect: [ :each | each accessor selector = #outputPath. ]).
	list := (root isKindOf: BrUngroupedList)
			ifTrue: [ root. ]
			ifFalse: [ (root
					allChildrenBreadthFirstSelect: [ :each | each isKindOf: BrUngroupedList. ])
					first. ].
	self assert: list items isEmpty.
	self assert: output contents equals: 'old output'.
	self assert: request sourcePath equals: ''.
	scripter pulseUntilReady.
	updates := 0.
	spawned := nil.
	form when: GtPhlowToolUpdateWish do: [ :event | updates := updates + 1. ].
	form when: GtPhlowObjectToSpawn do: [ :event | spawned := event. ].
	scripter
		clickStep: [ :step | 
			step
				// (GtMagritteActionElementId new description: request magritteAcceptAction). ].
	self waitUntil: [ request promise notNil. ].
	request promise wait.
	scripter pulseUntilReady.
	self assert: request result isSuccess.
	self assert: request result operation equals: #generateManifest.
	self assert: request basePath equals: ''.
	self
		assert: (manager manifestEntriesFrom: output) first repositoryPath
		equals: 'owner/repo'.
	self
		assert: (manager manifestEntriesFrom: output) first buildRef
		equals: 'refs/remotes/origin/main'.
	self assert: (self generationSourceSnapshotFor: fixture) equals: before.
	self assert: (checkout / 'sample.txt') contents equals: 'unstaged'.
	self assert: (checkout / 'untracked.txt') contents equals: 'untracked'.
	self assert: list items first == request result.
	self assert: manager operationResults first == request result.
	self assert: updates equals: 1.
	self assert: spawned notNil.
	^ {request.
		scripter.
		list.
		root}.
]

{ #category : #'examples - contextual generation' }
GtGitImageWorktreesExamples >> contextualGenerateStagedValidation [
	<gtExample>
	| fixture manager request output base form memento descriptions scripter |
	fixture := self manifestGenerationFixture.
	manager := fixture at: #manager.
	output := fixture at: #output.
	base := (fixture at: #root) / 'base.tsv'.

	base
		writeStreamDo: [ :stream | 
			stream
				nextPutAll: (String tab
						join: {'owner/repo'.
								((fixture at: #root) / 'origin') fullName.
								'refs/tags/retained-ref'.
								'bootstrap-alias'});
				lf. ].
	request := manager operationRequestFor: #generate.
	form := (request gtMagritteFor: GtPhlowView empty) asElement.
	scripter := BlScripter new
			model: request;
			element: form;
			yourself.
	scripter pulseUntilReady.
	scripter
		clickStep: [ :step | 
			step
				// (GtMagritteActionElementId new description: request magritteAcceptAction). ].
	self assert: request promise isNil.
	memento := form userData at: GtMagritteViewModel gtMementoSymbol.
	descriptions := request magritteDescription.
	#(sourcePath outputPath)
		do: [ :invalid | 
			memento
				write: (fixture at: #source) fullName
				using: (descriptions detect: [ :each | each accessor selector = #sourcePath. ]).
			memento
				write: output fullName
				using: (descriptions detect: [ :each | each accessor selector = #outputPath. ]).
			memento
				write: '   '
				using: (descriptions detect: [ :each | each accessor selector = invalid. ]).
			scripter pulseUntilReady.
			scripter
				clickStep: [ :step | 
					step
						// (GtMagritteActionElementId new description: request magritteAcceptAction). ].
			self assert: request promise isNil.
			self assert: request sourcePath equals: ''.
			self assert: request outputPath equals: ''.
			self
				assert: (memento
						readUsing: (descriptions detect: [ :each | each accessor selector = invalid. ]))
				equals: '   '.
			self assert: output exists not.
			self assert: manager operationResults isEmpty. ].
	memento
		write: (fixture at: #source) fullName
		using: (descriptions detect: [ :each | each accessor selector = #sourcePath. ]).
	memento
		write: output fullName
		using: (descriptions detect: [ :each | each accessor selector = #outputPath. ]).
	memento
		write: base fullName
		using: (descriptions detect: [ :each | each accessor selector = #basePath. ]).
	self assert: request basePath equals: ''.
	scripter pulseUntilReady.
	scripter
		clickStep: [ :step | 
			step
				// (GtMagritteActionElementId new description: request magritteAcceptAction). ].
	self waitUntil: [ request promise notNil. ].
	request promise wait.
	scripter pulseUntilReady.
	self assert: request result isSuccess.
	self
		assert: (manager manifestEntriesFrom: output) first buildRef
		equals: 'refs/tags/retained-ref'.
	self
		assert: (manager manifestEntriesFrom: output) first bootstrapAlias
		equals: 'bootstrap-alias'.
	self assert: manager operationResults first == request result.
	^ {request.
		scripter}.
]

{ #category : #'examples - contextual operations' }
GtGitImageWorktreesExamples >> contextualOperationsReplaceLauncher [
	<gtExample>
	| created manager before views actions host spawned labels pane roots scripter |
	created := self integrationFixture.
	manager := self managerForResult: created.
	before := self integrationCheckoutSnapshotFor: created.
	views := GtPhlowViewsCollector new
			fromObject: manager;
			collect.
	actions := GtPhlowActionsCollector new
			fromObject: manager;
			collect.
	self assert: views first title equals: 'Worktrees'.
	self assert: (views noneSatisfy: [ :each | each title = 'Operations'. ]).
	self assert: (actions noneSatisfy: [ :each | each label = 'Operations'. ]).
	self assert: (views anySatisfy: [ :each | each title = 'Results'. ]).
	host := BrButton new.
	spawned := OrderedCollection new.
	host when: GtPhlowObjectToSpawn do: [ :event | spawned add: event. ].
	labels := OrderedCollection new.
	#('Create image worktrees' 'Generate manifest')
		do: [ :label | 
			| action |
			action := actions detect: [ :each | each label = label. ].
			labels add: action label.
			action performActionOn: host. ].
	self
		assert: (spawned collect: [ :event | event tool object operation. ]) asSet
		equals: #(create generate) asSet.
	spawned
		do: [ :event | 
			self assert: event tool object promise isNil.
			self assert: event tool object result isNil. ].
	{manager branches first.
		manager workspaces first.
		manager registrations first}
		do: [ :context | labels addAll: (context contextualMenuActions collect: #label). ].
	self
		assert: labels asSet
		equals: (GtGitImageWorktreeOperation specifications collect: #second) asSet.
	self assert: manager operationResults isEmpty.
	self assert: (self integrationCheckoutSnapshotFor: created) equals: before.
	roots := {(views detect: [ :each | each title = 'Worktrees'. ]) asElement.
			(views detect: [ :each | each title = 'Results'. ]) asElement}.
	pane := BrVerticalPane new
			matchParent;
			yourself.
	#('Create image worktrees' 'Generate manifest')
		do: [ :label | 
			pane
				addChild: ((actions detect: [ :each | each label = label. ])
						asElement: [ :element | element. ]
						withHostElement: host). ].
	roots do: [ :each | pane addChild: (each height: 200). ].
	scripter := BlScripter new
			model: manager;
			element: pane;
			yourself.
	scripter pulseUntilReady.
	^ {manager.
		views.
		actions.
		labels.
		scripter}.
]

{ #category : #'examples - contextual pull' }
GtGitImageWorktreesExamples >> contextualPullBatchFixture [
	<gtExample>
	| manager origin result request |
	manager := self lifecycleFixture.
	origin := (manager cacheDirectory parent / 'origin') fullName.
	self
		writeManifestFor: manager
		rows: (#('owner/one' 'owner/two' 'owner/three')
				collect: [ :path | 
					{path.
						origin.
						'refs/remotes/origin/main'}. ]).
	result := manager createIn: manager cacheDirectory parent / 'image'.
	self assert: result isSuccess.
	request := manager branches first operationRequestFor: #pullOrigin.
	request
		targets: (request targets
				sorted: [ :a :b | a registration repositoryPath < b registration repositoryPath. ]).
	self assert: request targets size equals: 3.
	self assert: request isReady.
	^ request.
]

{ #category : #'examples - contextual pull' }
GtGitImageWorktreesExamples >> contextualPullBatchStopsOnFailure [
	<gtExample>
	| request manager selected failedCheckout lastCheckout lastHead outcome |
	request := self contextualPullBatchFixture.
	manager := request manager.
	self
		commitFile: 'upstream.txt'
		contents: 'new history'
		in: manager cacheDirectory parent / 'origin'.
	selected := request targets.
	failedCheckout := selected second registration checkoutDirectory.
	failedCheckout / 'sample.txt'
		writeStreamDo: [ :stream | stream nextPutAll: 'dirty checkout'. ].
	lastCheckout := selected third registration checkoutDirectory.
	lastHead := manager commitFor: 'HEAD' in: lastCheckout.
	outcome := request execute.
	self assert: outcome isPartial.
	self
		assert: (outcome outcomes collect: #second) asArray
		equals: #(completed failed notRun).
	self
		assert: (selected first registration checkoutDirectory / 'upstream.txt') exists.
	self assert: (manager commitFor: 'HEAD' in: lastCheckout) equals: lastHead.
	self assert: (lastCheckout / 'upstream.txt') exists not.
	self assert: outcome outcomes second third failed notEmpty.
	self assert: manager operationResults first == outcome.
	outcome allWorkspaces
		do: [ :workspace | self assert: workspace manager == manager. ].
	^ outcome.
]

{ #category : #'examples - contextual pull' }
GtGitImageWorktreesExamples >> contextualPullConfigurationRepair [
	<gtExample>
	| created manager validManifest request original |
	created := self integrationFixture.
	manager := self managerForResult: created.
	original := manager defaultManifest contents.
	validManifest := manager cacheDirectory parent / 'repair.tsv'.
	validManifest writeStreamDo: [ :stream | stream nextPutAll: original. ].
	manager
		gitRawAt: manager cacheDirectory / 'owner/repo'
		args: #('config' '--unset-all' 'branch.gt-images/image.gtIntegrationRef').
	self
		writeManifestFor: manager
		rows: {{'owner/repo'.
					(manager cacheDirectory parent / 'integration.git') fullName.
					'refs/tags/v1'}}.
	manager
		gitSucceedsAt: manager cacheDirectory / 'owner/repo'
		args: #('symbolic-ref' '--delete' 'refs/remotes/origin/HEAD').
	request := manager registrations first operationRequestFor: #pullOrigin.
	self assert: request isReady not.
	request manifestPath: validManifest fullName.
	self assert: request execute isSuccess.
	self assert: request result outcomes size equals: 1.
	^ request.
]

{ #category : #'examples - contextual pull' }
GtGitImageWorktreesExamples >> contextualPullEffectiveOriginPlanning [
	<gtExample>
	| created manager raw effective request before model |
	created := self integrationFixture.
	manager := self managerForResult: created.
	raw := (manager cacheDirectory parent / 'integration.git') fullName.
	effective := (manager cacheDirectory parent / 'effective.git') fullName.
	manager
		gitRawAt: manager cacheDirectory parent
		args: {'clone'.
				'--bare'.
				'--no-local'.
				raw.
				effective}.
	manager
		gitRawAt: manager cacheDirectory / 'owner/repo'
		args: {'config'.
				'url.' , effective , '.insteadOf'.
				raw}.
	before := self integrationCheckoutSnapshotFor: created.
	request := manager registrations first operationRequestFor: #pullOrigin.
	self assert: request isReady.
	self assert: request targets first originUrl equals: effective.
	model := GtGitRepository
			fromIcebergRepository: (IceGitCliRepository on: created workspace gitrepsDirectory / 'owner/repo').
	self assert: model effectiveFetchOrigin equals: effective.
	self
		assert: (manager
				gitTextAt: manager cacheDirectory / 'owner/repo'
				args: #('config' '--get' 'remote.origin.url'))
		equals: raw.
	self assert: (self integrationCheckoutSnapshotFor: created) equals: before.
	^ request.
]

{ #category : #'examples - contextual pull' }
GtGitImageWorktreesExamples >> contextualPullEffectiveOriginUsesFirstUrl [
	<gtExample>
	| created manager request raw |
	created := self integrationFixture.
	manager := self managerForResult: created.
	raw := (manager cacheDirectory parent / 'integration.git') fullName.
	manager
		gitRawAt: created workspace gitrepsDirectory / 'owner/repo'
		args: {'config'.
				'--add'.
				'remote.origin.url'.
				(manager cacheDirectory parent / 'secondary.git') fullName}.
	request := manager registrations first operationRequestFor: #pullOrigin.
	self assert: request targets first originUrl equals: raw.
	self
		assert: request targets first unavailableReason
		equals: 'Unexpected origin for: owner/repo'.
	self assert: request isReady not.
	^ request.
]

{ #category : #'examples - contextual pull' }
GtGitImageWorktreesExamples >> contextualPullEntryPoints [
	<gtExample>
	| created manager registration branch workspace host menus inspector before |
	created := self integrationFixture.
	manager := self managerForResult: created.
	registration := manager registrations first.
	branch := manager branches first.
	workspace := manager workspaces first.
	host := BrButton new.
	before := self integrationCheckoutSnapshotFor: created.
	menus := {(manager gtWorktreesFor: GtPhlowView empty)
				contextMenuItemsStencilFromActions
				value: host
				value: branch
				value: 1.
			(branch gtWorktreesFor: GtPhlowView empty) contextMenuItemsStencilFromActions
				value: host
				value: registration
				value: 1.
			(workspace gtWorktreesFor: GtPhlowView empty)
				contextMenuItemsStencilFromActions
				value: host
				value: registration
				value: 1}.
	self assert: menus first itemsCount equals: 3.
	self assert: (menus allButFirst allSatisfy: [ :menu | menu itemsCount = 4. ]).
	inspector := registration gtActionPullOriginFor: GtPhlowAction new.
	self assert: inspector label equals: 'Pull from origin'.
	self assert: (self integrationCheckoutSnapshotFor: created) equals: before.
	self assert: manager operationResults isEmpty.
	self
		advanceIntegrationOriginFor: manager
		file: 'entry.txt'
		contents: 'inspector pull'.
	inspector performActionOn: host.
	self waitUntil: [ manager operationResults notEmpty. ].
	self assert: manager operationResults first isSuccess.
	self
		assert: (registration checkoutDirectory / 'entry.txt') contents
		equals: 'inspector pull'.
	^ {menus.
		inspector asElement: [ :button | button. ] withHostElement: host.
		manager}.
]

{ #category : #'examples - contextual pull' }
GtGitImageWorktreesExamples >> contextualPullExpectedDestinationGuard [
	<gtExample>
	| created manager before refs outcome |
	created := self integrationFixture.
	manager := self managerForResult: created.
	before := self integrationCheckoutSnapshotFor: created.
	refs := manager
			gitRawAt: manager cacheDirectory / 'owner/repo'
			args: #('show-ref').
	outcome := manager
			pullOriginFor: 'owner/repo'
			in: created workspace directory
			manifest: manager defaultManifestPath
			expectedDestination: {(manager cacheDirectory parent / 'integration.git')
						fullName.
					'refs/remotes/origin/other'}.
	self assert: outcome isSuccess not.
	self
		assert: (outcome failed first at: #value) messageText
		equals: 'Integration destination changed after review; no pull was run.'.
	self assert: (self integrationCheckoutSnapshotFor: created) equals: before.
	self
		assert: (manager gitRawAt: manager cacheDirectory / 'owner/repo' args: #('show-ref'))
		equals: refs.
	^ outcome.
]

{ #category : #'examples - contextual pull' }
GtGitImageWorktreesExamples >> contextualPullFromEffectiveOrigin [
	<gtExample>
	| request manager effective upstream outcome |
	request := self contextualPullEffectiveOriginPlanning.
	manager := request manager.
	effective := request targets first originUrl asFileReference.
	self
		commitFile: 'rewritten-fetch.txt'
		contents: 'effective fetch origin'
		in: manager cacheDirectory parent / 'origin'.
	manager
		gitRawAt: effective
		args: {'fetch'.
				(manager cacheDirectory parent / 'origin') fullName.
				'refs/heads/main:refs/heads/main'}.
	upstream := manager commitFor: 'refs/heads/main' in: effective.
	self
		assert: (manager
				commitFor: 'refs/heads/main'
				in: manager cacheDirectory parent / 'integration.git') ~= upstream.
	outcome := request execute.
	self assert: outcome isSuccess.
	self
		assert: (manager
				commitFor: 'HEAD'
				in: request targets first registration checkoutDirectory)
		equals: upstream.
	self
		assert: (request targets first registration checkoutDirectory / 'rewritten-fetch.txt')
				contents
		equals: 'effective fetch origin'.
	^ outcome.
]

{ #category : #'examples - contextual pull' }
GtGitImageWorktreesExamples >> contextualPullMissingConfiguration [
	<gtExample>
	| created manager request before central scripter |
	created := self integrationFixture.
	manager := self managerForResult: created.
	central := manager cacheDirectory / 'owner/repo'.
	manager
		gitRawAt: central
		args: #('config' '--unset-all' 'branch.gt-images/image.gtIntegrationRef').
	self
		writeManifestFor: manager
		rows: {{'owner/repo'.
					(manager cacheDirectory parent / 'integration.git') fullName.
					'refs/tags/v1'}}.
	before := self integrationCheckoutSnapshotFor: created.
	manager
		gitSucceedsAt: manager cacheDirectory / 'owner/repo'
		args: #('symbolic-ref' '--delete' 'refs/remotes/origin/HEAD').
	request := manager registrations first operationRequestFor: #pullOrigin.
	self assert: request isReady not.
	self
		assert: request targets first unavailableReason
		equals: 'Origin default branch is unavailable: refs/remotes/origin/HEAD must be symbolic.'.
	scripter := BlScripter new.
	scripter
		model: request;
		element: (request gtMagritteFor: GtPhlowView empty) asElement.
	scripter pulse.
	self assert: scripter element class equals: BrVerticalPane.
	self assert: (self integrationCheckoutSnapshotFor: created) equals: before.
	self assert: manager operationResults isEmpty.
	^ scripter.
]

{ #category : #'examples - contextual pull' }
GtGitImageWorktreesExamples >> contextualPullPlanning [
	<gtExample>
	| created manager registration request before repositories scripter |
	created := self integrationFixture.
	manager := self managerForResult: created.
	registration := manager registrations first.
	before := self integrationCheckoutSnapshotFor: created.
	repositories := IceRepository repositories asArray.
	request := registration operationRequestFor: #pullOrigin.
	self assert: request isReady.
	self assert: request repositoryPath equals: registration repositoryPath.
	self assert: request imagePath equals: created workspace directory fullName.
	self
		assert: request targets first integrationRef
		equals: 'refs/remotes/origin/main'.
	self
		assert: request targets first originUrl
		equals: (manager cacheDirectory parent / 'integration.git') fullName.
	self assert: request targets first selected.
	self assert: registration contextualMenuActions size equals: 4.
	self
		assert: registration contextualMenuActions first label
		equals: 'Pull from origin'.
	self assert: manager branches first contextualMenuActions size equals: 3.
	self
		assert: (registration gtActionPullOriginFor: GtPhlowAction new) label
		equals: 'Pull from origin'.
	scripter := BlScripter new.
	scripter
		model: request;
		element: (request gtMagritteFor: GtPhlowView empty) asElement.
	scripter pulse.
	self assert: scripter element class equals: BrVerticalPane.
	self assert: (self integrationCheckoutSnapshotFor: created) equals: before.
	self assert: IceRepository repositories asArray equals: repositories.
	self assert: manager operationResults isEmpty.
	^ scripter.
]

{ #category : #'examples - contextual pull' }
GtGitImageWorktreesExamples >> contextualPullPreservesNestedProgress [
	<gtExample>
	| target child outcome |
	target := GtGitImageWorktreePullTarget new
			registration: (GtGitImageRegisteredWorktree new
					repositoryPath: 'owner/repo';
					yourself);
			yourself.
	child := GtGitImageWorktreeOperationResult new
			operation: #pullOrigin;
			record: nil
				phase: #pull
				status: #completed
				value: 'Pulled selected checkout';
			record: nil
				phase: #refresh
				status: #failed
				value: Error new;
			yourself.
	outcome := GtGitImageWorktreePullResult new
			operation: #pullOrigin;
			addTarget: target
				status: #failed
				value: child;
			yourself.
	self assert: outcome completed isEmpty.
	self assert: outcome failed size equals: 1.
	self assert: outcome isPartial.
	self assert: outcome outcomes first third == child.
	^ outcome.
]

{ #category : #'examples - contextual pull' }
GtGitImageWorktreesExamples >> contextualPullRefreshCommitsConfiguration [
	<gtExample>
	| created manager original alternative request form memento description action toolbar pane scripter targetsView |
	created := self integrationFixture.
	manager := self managerForResult: created.
	original := manager defaultManifest contents.
	alternative := manager cacheDirectory parent / 'staged-repair.tsv'.
	alternative writeStreamDo: [ :stream | stream nextPutAll: original. ].
	manager
		gitRawAt: manager cacheDirectory / 'owner/repo'
		args: #('config' '--unset-all' 'branch.gt-images/image.gtIntegrationRef').
	self
		writeManifestFor: manager
		rows: {{'owner/repo'.
					(manager cacheDirectory parent / 'integration.git') fullName.
					'refs/tags/v1'}}.
	manager
		gitSucceedsAt: manager cacheDirectory / 'owner/repo'
		args: #('symbolic-ref' '--delete' 'refs/remotes/origin/HEAD').
	request := manager registrations first operationRequestFor: #pullOrigin.
	self assert: request isReady not.
	form := (request gtMagritteFor: GtPhlowView empty) asElement.
	memento := (form
			allChildrenBreadthFirstSelect: [ :each | each userData includesKey: GtMagritteViewModel gtMementoSymbol. ])
			first userData at: GtMagritteViewModel gtMementoSymbol.
	description := request magritteDescription
			detect: [ :each | each accessor selector = #manifestPath. ].
	memento write: alternative fullName using: description.
	self assert: request manifestPath equals: manager defaultManifestPath.
	action := request gtActionRefreshTargetsFor: GtPhlowAction new.
	toolbar := action asElement: [ :button | button. ] withHostElement: form.
	pane := BrVerticalPane new
			matchParent;
			addChild: toolbar;
			addChild: form;
			yourself.
	scripter := BlScripter new.
	scripter
		model: request;
		element: pane.
	action performActionOn: toolbar.
	self assert: request manifestPath equals: alternative fullName.
	self assert: request isReady.
	self
		assert: request targets first integrationRef
		equals: 'refs/remotes/origin/main'.
	targetsView := request gtTargetsFor: GtPhlowView empty.
	self
		assert: targetsView itemsProviderComputation value first integrationRef
		equals: 'refs/remotes/origin/main'.
	scripter := BlScripter new.
	scripter
		model: request;
		element: (request gtMagritteFor: GtPhlowView empty) asElement.
	scripter pulse.
	self assert: manager operationResults isEmpty.
	^ scripter.
]

{ #category : #'examples - contextual pull' }
GtGitImageWorktreesExamples >> contextualPullRefreshOnTargetsTab [
	<gtExample>
	| created manager request originalTargets tab action toolbar pane scripter |
	created := self integrationFixture.
	manager := self managerForResult: created.
	request := manager registrations first operationRequestFor: #pullOrigin.
	originalTargets := request targets.
	tab := (request gtTargetsFor: GtPhlowView empty) asElement.
	action := request gtActionRefreshTargetsFor: GtPhlowAction new.
	toolbar := action asElement: [ :button | button. ] withHostElement: tab.
	pane := BrVerticalPane new
			matchParent;
			addChild: toolbar;
			addChild: tab;
			yourself.
	scripter := BlScripter new.
	scripter
		model: request;
		element: pane.
	action performActionOn: toolbar.
	self assert: request targets ~~ originalTargets.
	self assert: request isReady.
	self
		assert: request targets first integrationRef
		equals: 'refs/remotes/origin/main'.
	self assert: manager operationResults isEmpty.
	^ scripter.
]

{ #category : #'examples - contextual pull' }
GtGitImageWorktreesExamples >> contextualPullRefreshRetainsInvalidConfiguration [
	<gtExample>
	| created manager request originalTargets originalManifest form memento description action toolbar pane spawned updates scripter |
	created := self integrationFixture.
	manager := self managerForResult: created.
	request := manager registrations first operationRequestFor: #pullOrigin.
	originalTargets := request targets.
	originalManifest := request manifestPath.
	form := (request gtMagritteFor: GtPhlowView empty) asElement.
	memento := (form
			allChildrenBreadthFirstSelect: [ :each | each userData includesKey: GtMagritteViewModel gtMementoSymbol. ])
			first userData at: GtMagritteViewModel gtMementoSymbol.
	description := request magritteDescription
			detect: [ :each | each accessor selector = #manifestPath. ].
	memento write: '' using: description.
	action := request gtActionRefreshTargetsFor: GtPhlowAction new.
	toolbar := action asElement: [ :button | button. ] withHostElement: form.
	pane := BrVerticalPane new
			matchParent;
			addChild: toolbar;
			addChild: form;
			yourself.
	spawned := OrderedCollection new.
	updates := OrderedCollection new.
	pane when: GtPhlowObjectToSpawn do: [ :event | spawned add: event. ].
	pane when: GtPhlowToolUpdateWish do: [ :event | updates add: event. ].
	scripter := BlScripter new.
	scripter
		model: request;
		element: pane.
	action performActionOn: toolbar.
	self assert: request manifestPath equals: originalManifest.
	self assert: (memento readUsing: description) equals: ''.
	self assert: request targets == originalTargets.
	self assert: spawned size equals: 1.
	self assert: updates isEmpty.
	self assert: manager operationResults isEmpty.
	self assert: request isRunning not.
	^ {scripter.
		spawned first}.
]

{ #category : #'examples - contextual pull' }
GtGitImageWorktreesExamples >> contextualPullRejectsChangedDestination [
	<gtExample>
	| created manager request before outcome |
	created := self integrationFixture.
	manager := self managerForResult: created.
	request := manager registrations first operationRequestFor: #pullOrigin.
	self assert: request isReady.
	before := self integrationCheckoutSnapshotFor: created.
	manager
		gitRawAt: manager cacheDirectory / 'owner/repo'
		args: #('config' 'branch.gt-images/image.gtIntegrationRef' 'refs/remotes/origin/other').
	outcome := request execute.
	self assert: outcome isSuccess not.
	self assert: outcome completed isEmpty.
	self
		assert: (outcome outcomes first third messageText
				includesSubstring: 'destination changed').
	self assert: (self integrationCheckoutSnapshotFor: created) equals: before.
	^ outcome.
]

{ #category : #'examples - contextual pull' }
GtGitImageWorktreesExamples >> contextualPullRejectsChangedEffectiveOrigin [
	<gtExample>
	| created manager checkout request reviewed before refs fetchHead fetchBefore outcome direct |
	created := self integrationFixture.
	manager := self managerForResult: created.
	checkout := created workspace gitrepsDirectory / 'owner/repo'.
	request := manager registrations first operationRequestFor: #pullOrigin.
	self assert: request isReady.
	reviewed := request targets first originUrl.
	before := self integrationCheckoutSnapshotFor: created.
	refs := manager
			gitRawAt: manager cacheDirectory / 'owner/repo'
			args: #('show-ref').
	fetchHead := (manager
			gitTextAt: checkout
			args: #('rev-parse' '--path-format=absolute' '--git-path' 'FETCH_HEAD'))
			asFileReference.
	fetchBefore := fetchHead exists
			ifTrue: [ fetchHead binaryReadStreamDo: [ :stream | stream upToEnd. ]. ]
			ifFalse: [ nil. ].
	manager
		gitRawAt: checkout
		args: {'config'.
				'url.' , (manager cacheDirectory parent / 'never-fetch.git') fullName
					, '.insteadOf'.
				reviewed}.
	self
		assert: (manager gitTextAt: checkout args: #('remote' 'get-url' 'origin')) ~= reviewed.
	outcome := request execute.
	self assert: outcome isSuccess not.
	self assert: request targets first originUrl equals: reviewed.
	self assert: outcome outcomes first first originUrl equals: reviewed.
	self
		assert: (outcome outcomes first third messageText
				includesSubstring: 'destination changed').
	direct := manager
			pullOriginFor: 'owner/repo'
			in: created workspace directory
			manifest: manager defaultManifestPath
			expectedDestination: {reviewed.
					'refs/remotes/origin/main'}.
	self assert: direct isSuccess not.
	self
		assert: (direct failed first at: #value) messageText
		equals: 'Origin fetch destination changed after review; no fetch was run.'.
	self
		assert: (manager gitRawAt: manager cacheDirectory / 'owner/repo' args: #('show-ref'))
		equals: refs.
	self assert: (self integrationCheckoutSnapshotFor: created) equals: before.
	self
		assert: (fetchHead exists
				ifTrue: [ fetchHead binaryReadStreamDo: [ :stream | stream upToEnd. ]. ]
				ifFalse: [ nil. ])
		equals: fetchBefore.
	^ {request.
		outcome.
		direct}.
]

{ #category : #'examples - contextual pull' }
GtGitImageWorktreesExamples >> contextualPullRejectsChangedRawOrigin [
	<gtExample>
	| created manager request before refs outcome |
	created := self integrationFixture.
	manager := self managerForResult: created.
	request := manager registrations first operationRequestFor: #pullOrigin.
	self assert: request isReady.
	before := self integrationCheckoutSnapshotFor: created.
	refs := manager
			gitRawAt: manager cacheDirectory / 'owner/repo'
			args: #('show-ref').
	manager
		gitRawAt: manager cacheDirectory / 'owner/repo'
		args: {'config'.
				'remote.origin.url'.
				(manager cacheDirectory parent / 'changed-origin.git') fullName}.
	outcome := request execute.
	self assert: outcome isSuccess not.
	self
		assert: outcome outcomes first third messageText
		equals: 'Unexpected origin for: owner/repo'.
	self assert: (self integrationCheckoutSnapshotFor: created) equals: before.
	self
		assert: (manager gitRawAt: manager cacheDirectory / 'owner/repo' args: #('show-ref'))
		equals: refs.
	^ outcome.
]

{ #category : #'examples - contextual pull' }
GtGitImageWorktreesExamples >> contextualPullRejectsCollisions [
	<gtExample>
	| created manager registration request central duplicate output before outcome |
	created := self integrationFixture.
	manager := self managerForResult: created.
	registration := manager registrations first.
	request := registration operationRequestFor: #pullOrigin.
	self assert: request isReady.
	before := self integrationCheckoutSnapshotFor: created.
	central := manager cacheDirectory / 'owner/repo'.
	duplicate := central parent / 'collision'.
	output := GtExternalProcessBuilder new
			command: 'cp';
			args: {'-a'.
					'--'.
					central fullName.
					duplicate fullName};
			output.
	self assert: output status isSuccess.
	self assert: manager registrations size equals: 2.
	outcome := request execute.
	self assert: outcome isSuccess not.
	self assert: outcome completed isEmpty.
	self assert: outcome outcomes first second equals: #failed.
	self
		assert: (outcome outcomes first third messageText includesSubstring: 'ambiguous').
	self assert: (registration operationRequestFor: #pullOrigin) isReady not.
	self assert: (self integrationCheckoutSnapshotFor: created) equals: before.
	^ outcome.
]

{ #category : #'examples - contextual pull' }
GtGitImageWorktreesExamples >> contextualPullRejectsStaleRegistration [
	<gtExample>
	| created manager request before outcome |
	created := self integrationFixture.
	manager := self managerForResult: created.
	request := manager registrations first operationRequestFor: #pullOrigin.
	self assert: request isReady.
	manager
		gitRawAt: created workspace gitrepsDirectory / 'owner/repo'
		args: #('checkout' '--detach').
	before := manager
			gitRawAt: created workspace gitrepsDirectory / 'owner/repo'
			args: #('status' '--porcelain=v1').
	outcome := request execute.
	self assert: outcome isSuccess not.
	self assert: outcome completed isEmpty.
	self
		assert: (outcome outcomes first third messageText
				includesSubstring: 'registration changed').
	self
		assert: (manager
				gitRawAt: created workspace gitrepsDirectory / 'owner/repo'
				args: #('status' '--porcelain=v1'))
		equals: before.
	^ outcome.
]

{ #category : #'examples - contextual pull' }
GtGitImageWorktreesExamples >> contextualPullSelection [
	<gtExample>
	| request manager omitted omittedHead result |
	request := self contextualPullBatchFixture.
	manager := request manager.
	omitted := request targets second.
	omitted selected: false.
	omittedHead := manager
			commitFor: 'HEAD'
			in: omitted registration checkoutDirectory.
	self
		commitFile: 'selected.txt'
		contents: 'only selected checkouts'
		in: manager cacheDirectory parent / 'origin'.
	result := request execute.
	self assert: result isSuccess.
	self assert: result outcomes size equals: 2.
	self
		assert: (manager commitFor: 'HEAD' in: omitted registration checkoutDirectory)
		equals: omittedHead.
	self
		assert: (omitted registration checkoutDirectory / 'selected.txt') exists not.
	^ result.
]

{ #category : #'examples - contextual pull' }
GtGitImageWorktreesExamples >> contextualPullSingleAsync [
	<gtExample>
	| created manager request branch upstream first second changes |
	created := self integrationFixture.
	manager := self managerForResult: created.
	branch := manager branches first.
	upstream := self
			advanceIntegrationOriginFor: manager
			file: 'contextual.txt'
			contents: 'new origin history'.
	request := manager registrations first operationRequestFor: #pullOrigin.
	self assert: request isReady.
	changes := OrderedCollection new.
	manager announcer
		when: GtGitImageWorktreesChanged
		do: [ :event | changes add: event. ]
		for: changes.
	manager
		withCacheLockDo: [ first := request startWithCompletion: [  ].
			self waitUntil: [ request isRunning. ].
			request targets first selected: false.
			second := request
					startWithCompletion: [ self error: 'Duplicate completion'. ].
			self assert: first == second. ].
	first wait.
	self assert: request result isSuccess.
	self assert: request result outcomes size equals: 1.
	self assert: request result outcomes first second equals: #completed.
	self assert: branch currentRegistrations first head equals: upstream.
	self assert: branch registrations first head ~= upstream.
	self assert: manager operationResults first == request result.
	self assert: changes size equals: 1.
	manager announcer unsubscribe: changes.
	^ request.
]

{ #category : #'examples - contextual push' }
GtGitImageWorktreesExamples >> contextualPushBatchFixture [
	<gtExample>
	| manager source rows created request |
	manager := self lifecycleFixture.
	source := manager cacheDirectory parent / 'origin'.
	rows := #('one' 'two' 'three')
			collect: [ :name | 
				| remote |
				remote := manager cacheDirectory parent / ('push-' , name , '.git').
				manager
					gitRawAt: source
					args: {'clone'.
							'--bare'.
							'--no-local'.
							source fullName.
							remote fullName}.
				{'owner/' , name.
					remote fullName.
					'refs/remotes/origin/main'}. ].
	self writeManifestFor: manager rows: rows.
	created := manager createIn: manager cacheDirectory parent / 'image'.
	self assert: created isSuccess.
	manager registrations
		do: [ :registration | 
			manager
				gitRawAt: registration centralDirectory
				args: #('config' 'user.name' 'GT Example').
			manager
				gitRawAt: registration centralDirectory
				args: #('config' 'user.email' 'gt-example@example.invalid').
			manager
				gitRawAt: registration centralDirectory
				args: #('config' 'commit.gpgsign' 'false').
			manager
				gitRawAt: registration centralDirectory
				args: #('config' 'core.hooksPath' '/dev/null').
			self
				commitFile: 'image.txt'
				contents: registration repositoryPath
				in: registration checkoutDirectory. ].
	request := manager branches first operationRequestFor: #pushOrigin.
	request
		targets: (request targets
				sorted: [ :a :b | a registration repositoryPath < b registration repositoryPath. ]).
	self assert: request isReady.
	self assert: request targets size equals: 3.
	^ request.
]

{ #category : #'examples - contextual push' }
GtGitImageWorktreesExamples >> contextualPushBatchStopsOnFailure [
	<gtExample>
	| request manager selected before outcome |
	request := self contextualPushBatchFixture.
	manager := request manager.
	selected := request targets.
	manager
		gitRawAt: selected second originUrl asFileReference
		args: #('config' 'receive.maxInputSize' '1').
	before := manager
			commitFor: 'refs/heads/main'
			in: selected third originUrl asFileReference.
	outcome := request execute.
	self assert: outcome isPartial.
	self
		assert: (outcome outcomes collect: #second) asArray
		equals: #(completed failed notRun).
	self
		assert: (manager
				commitFor: 'refs/heads/main'
				in: selected first originUrl asFileReference)
		equals: selected first registration head.
	self
		assert: (manager
				commitFor: 'refs/heads/main'
				in: selected third originUrl asFileReference)
		equals: before.
	self
		assert: (outcome outcomes second third failed first at: #value) args first
		equals: 'push'.
	^ outcome.
]

{ #category : #'examples - contextual push' }
GtGitImageWorktreesExamples >> contextualPushDuplicateSelectionUi [
	<gtExample>
	| fixture manager request scripter boxes |
	fixture := self contextualPullBatchFixture.
	manager := fixture manager.
	request := manager branches first operationRequestFor: #pushOrigin.
	scripter := BlScripter new.
	scripter
		model: request;
		element: (request gtMagritteFor: GtPhlowView empty) asElement.
	scripter pulseUntilReady.
	self assertError: [ request startWithCompletion: [  ]. ].
	self assert: request promise isNil.
	self assert: manager operationResults isEmpty.
	boxes := scripter element
			allChildrenBreadthFirstSelect: [ :each | each isKindOf: BrCheckbox. ].
	self assert: boxes size equals: 3.
	boxes second uncheck.
	boxes third uncheck.
	scripter pulse.
	self assert: (request targets count: #selected) equals: 1.
	request validateConfirmation.
	self assert: (request issueFor: request targets first) isEmpty.
	^ scripter.
]

{ #category : #'examples - contextual push' }
GtGitImageWorktreesExamples >> contextualPushDuplicateUrlAliases [
	<gtExample>
	| fixture manager request origin alias |
	fixture := self contextualPullBatchFixture.
	manager := fixture manager.
	origin := manager cacheDirectory parent / 'origin'.
	manager
		gitRawAt: manager cacheDirectory / 'owner/one'
		args: {'config'.
				'remote.origin.pushurl'.
				origin asUrl asString}.
	alias := manager cacheDirectory parent / 'origin:alias'.
	self link: origin fullName to: alias.
	manager
		gitRawAt: manager cacheDirectory / 'owner/two'
		args: {'config'.
				'remote.origin.pushurl'.
				alias fullName}.
	request := manager branches first operationRequestFor: #pushOrigin.
	self assert: request targets first unavailableReason isNil.
	self assert: (request targets collect: #destinationKey) asSet size equals: 1.
	self assertError: [ request validateConfirmation. ].
	^ request.
]

{ #category : #'examples - contextual push' }
GtGitImageWorktreesExamples >> contextualPushFromRenderedConfirmation [
	<gtExample>
	| request manager scripter acceptId |
	request := self contextualPushBatchFixture.
	manager := request manager.
	scripter := BlScripter new.
	scripter
		model: request;
		element: (request gtMagritteFor: GtPhlowView empty) asElement.
	self assert: manager operationResults isEmpty.
	acceptId := GtMagritteActionElementId new
			description: request magritteAcceptAction.
	scripter clickStep: [ :step | step // acceptId. ].
	self waitUntil: [ request promise notNil. ].
	request promise wait.
	scripter pulseUntilReady.
	self assert: request result isSuccess.
	self assert: request result outcomes size equals: 3.
	request result outcomes
		do: [ :each | 
			self
				assert: (manager commitFor: 'refs/heads/main' in: each first originUrl asFileReference)
				equals: each first registration head. ].
	^ scripter.
]

{ #category : #'examples - contextual push' }
GtGitImageWorktreesExamples >> contextualPushGuardsImmediatelyBeforePublishing [
	<gtExample>
	| created manager checkout origin alternate request before refs otherRefs hooks hook output worktrees outcome |
	created := self integrationFixture.
	manager := self managerForResult: created.
	checkout := created workspace gitrepsDirectory / 'owner/repo'.
	origin := manager cacheDirectory parent / 'integration.git'.
	alternate := manager cacheDirectory parent / 'late-push.git'.
	manager
		gitRawAt: origin
		args: {'clone'.
				'--bare'.
				'--no-local'.
				origin fullName.
				alternate fullName}.
	self
		commitFile: 'late.txt'
		contents: 'must not publish'
		in: checkout.
	request := manager registrations first operationRequestFor: #pushOrigin.
	self assert: request isReady.
	refs := manager gitRawAt: origin args: #('show-ref').
	otherRefs := manager gitRawAt: alternate args: #('show-ref').
	before := self integrationCheckoutSnapshotFor: created.
	worktrees := manager
			gitRawAt: checkout
			args: #('worktree' 'list' '--porcelain' '-z').
	hooks := (manager cacheDirectory parent / 'late-hooks') ensureCreateDirectory.
	hook := hooks / 'post-merge'.
	hook
		writeStreamDo: [ :stream | 
			stream
				nextPutAll: (String lf
						join: {'#!/bin/sh'.
								'git config remote.origin.pushurl "' , alternate fullName , '"'.
								''}). ].
	output := GtExternalProcessBuilder new
			command: 'chmod';
			args: {'u+x'.
					hook fullName};
			output.
	self assert: output status isSuccess.
	manager
		gitRawAt: checkout
		args: {'config'.
				'core.hooksPath'.
				hooks fullName}.
	outcome := request execute.
	self assert: outcome isSuccess not.
	self
		assert: (outcome outcomes first third failed first at: #value) messageText
		equals: 'Push destination changed after review; no push was run.'.
	self assert: (manager gitRawAt: origin args: #('show-ref')) equals: refs.
	self
		assert: (manager gitRawAt: alternate args: #('show-ref'))
		equals: otherRefs.
	self assert: (self integrationCheckoutSnapshotFor: created) equals: before.
	self
		assert: (manager gitRawAt: checkout args: #('worktree' 'list' '--porcelain' '-z'))
		equals: worktrees.
	^ outcome.
]

{ #category : #'examples - contextual push' }
GtGitImageWorktreesExamples >> contextualPushGuardsReviewedCommit [
	<gtExample>
	| created manager checkout request reviewed refs outcome |
	created := self integrationFixture.
	manager := self managerForResult: created.
	checkout := created workspace gitrepsDirectory / 'owner/repo'.
	self
		commitFile: 'reviewed.txt'
		contents: 'reviewed commit'
		in: checkout.
	request := manager registrations first operationRequestFor: #pushOrigin.
	self assert: request isReady.
	reviewed := request targets first expectedDestination.
	refs := manager
			gitRawAt: manager cacheDirectory parent / 'integration.git'
			args: #('show-ref').
	self
		commitFile: 'later.txt'
		contents: 'not reviewed'
		in: checkout.
	outcome := manager
			pushOriginFor: 'owner/repo'
			in: created workspace directory
			manifest: manager defaultManifestPath
			expectedDestination: reviewed.
	self assert: outcome isSuccess not.
	self
		assert: (outcome failed first at: #value) messageText
		equals: 'Image history changed after review; no push was run.'.
	self
		assert: (manager
				gitRawAt: manager cacheDirectory parent / 'integration.git'
				args: #('show-ref'))
		equals: refs.
	self assert: (checkout / 'later.txt') contents equals: 'not reviewed'.
	^ outcome.
]

{ #category : #'examples - contextual push' }
GtGitImageWorktreesExamples >> contextualPushMenusOnlyConfirm [
	<gtExample>
	| fixture manager branch registration workspace host menus spawned request scripter buttons refs |
	fixture := self contextualPushBatchFixture.
	manager := fixture manager.
	branch := manager branches first.
	registration := manager registrations first.
	workspace := manager workspaces first.
	refs := fixture targets
			collect: [ :target | manager commitFor: 'refs/heads/main' in: target originUrl asFileReference. ].
	host := BrButton new.
	spawned := OrderedCollection new.
	host when: GtPhlowObjectToSpawn do: [ :event | spawned add: event. ].
	menus := {(manager gtWorktreesFor: GtPhlowView empty)
				contextMenuItemsStencilFromActions
				value: host
				value: branch
				value: 1.
			(branch gtWorktreesFor: GtPhlowView empty) contextMenuItemsStencilFromActions
				value: host
				value: registration
				value: 1.
			(workspace gtWorktreesFor: GtPhlowView empty)
				contextMenuItemsStencilFromActions
				value: host
				value: registration
				value: 1}.
	menus
		do: [ :menu | 
			self
				assert: menu itemsCount
				equals: (menu == menus first ifTrue: [ 3. ] ifFalse: [ 4. ]).
			menu items second action
				value: host
				value: nil
				value: nil. ].
	(registration gtActionPushOriginFor: GtPhlowAction new) performActionOn: host.
	self assert: spawned size equals: 4.
	spawned
		do: [ :event | 
			self assert: event tool object class equals: GtGitImageWorktreePushOperation.
			self assert: event tool object promise isNil.
			self assert: event tool object isRunning not. ].
	request := spawned first tool object.
	self assert: request targets size equals: 3.
	self
		assert: spawned second tool object repositoryPath
		equals: registration repositoryPath.
	self assert: manager operationResults isEmpty.
	self
		assert: (fixture targets
				collect: [ :target | manager commitFor: 'refs/heads/main' in: target originUrl asFileReference. ])
		equals: refs.
	scripter := BlScripter new.
	scripter
		model: request;
		element: (request gtMagritteFor: GtPhlowView empty) asElement.
	scripter pulse.
	buttons := scripter element
			allChildrenBreadthFirstSelect: [ :each | each isKindOf: GtMagritteActionElement. ].
	self
		assert: (buttons anySatisfy: [ :button | button label asString = 'Push'. ]).
	^ {menus.
		request.
		scripter}.
]

{ #category : #'examples - contextual push' }
GtGitImageWorktreesExamples >> contextualPushMultipleUrlsAreUnavailable [
	<gtExample>
	| created manager checkout request refs outcome |
	created := self integrationFixture.
	manager := self managerForResult: created.
	checkout := created workspace gitrepsDirectory / 'owner/repo'.
	manager
		gitRawAt: checkout
		args: {'config'.
				'--add'.
				'remote.origin.pushurl'.
				(manager cacheDirectory parent / 'integration.git') fullName}.
	manager
		gitRawAt: checkout
		args: {'config'.
				'--add'.
				'remote.origin.pushurl'.
				(manager cacheDirectory parent / 'second.git') fullName}.
	refs := manager
			gitRawAt: manager cacheDirectory parent / 'integration.git'
			args: #('show-ref').
	request := manager registrations first operationRequestFor: #pushOrigin.
	self assert: request isReady not.
	self
		assert: request targets first unavailableReason
		equals: 'Push requires exactly one effective origin push URL.'.
	self assertError: [ request startWithCompletion: [  ]. ].
	self assert: request promise isNil.
	outcome := request execute.
	self assert: outcome isSuccess not.
	self
		assert: (manager
				gitRawAt: manager cacheDirectory parent / 'integration.git'
				args: #('show-ref'))
		equals: refs.
	^ request.
]

{ #category : #'examples - contextual push' }
GtGitImageWorktreesExamples >> contextualPushRefreshCommitsConfiguration [
	<gtExample>
	| created manager original alternative request form memento description action toolbar pane scripter targetsView |
	created := self integrationFixture.
	manager := self managerForResult: created.
	original := manager defaultManifest contents.
	alternative := manager cacheDirectory parent / 'staged-repair.tsv'.
	alternative writeStreamDo: [ :stream | stream nextPutAll: original. ].
	manager
		gitRawAt: manager cacheDirectory / 'owner/repo'
		args: #('config' '--unset-all' 'branch.gt-images/image.gtIntegrationRef').
	self
		writeManifestFor: manager
		rows: {{'owner/repo'.
					(manager cacheDirectory parent / 'integration.git') fullName.
					'refs/tags/v1'}}.
	manager
		gitSucceedsAt: manager cacheDirectory / 'owner/repo'
		args: #('symbolic-ref' '--delete' 'refs/remotes/origin/HEAD').
	request := manager registrations first operationRequestFor: #pushOrigin.
	self assert: request isReady not.
	form := (request gtMagritteFor: GtPhlowView empty) asElement.
	memento := (form
			allChildrenBreadthFirstSelect: [ :each | each userData includesKey: GtMagritteViewModel gtMementoSymbol. ])
			first userData at: GtMagritteViewModel gtMementoSymbol.
	description := request magritteDescription
			detect: [ :each | each accessor selector = #manifestPath. ].
	memento write: alternative fullName using: description.
	self assert: request manifestPath equals: manager defaultManifestPath.
	action := request gtActionRefreshTargetsFor: GtPhlowAction new.
	toolbar := action asElement: [ :button | button. ] withHostElement: form.
	pane := BrVerticalPane new
			matchParent;
			addChild: toolbar;
			addChild: form;
			yourself.
	scripter := BlScripter new.
	scripter
		model: request;
		element: pane.
	action performActionOn: toolbar.
	self assert: request manifestPath equals: alternative fullName.
	self assert: request isReady.
	self
		assert: request targets first integrationRef
		equals: 'refs/remotes/origin/main'.
	targetsView := request gtTargetsFor: GtPhlowView empty.
	self
		assert: targetsView itemsProviderComputation value first integrationRef
		equals: 'refs/remotes/origin/main'.
	scripter := BlScripter new.
	scripter
		model: request;
		element: (request gtMagritteFor: GtPhlowView empty) asElement.
	scripter pulse.
	self assert: manager operationResults isEmpty.
	^ scripter.
]

{ #category : #'examples - contextual push' }
GtGitImageWorktreesExamples >> contextualPushRejectsChangedPushRewrite [
	<gtExample>
	| created manager checkout request reviewed before refs outcome direct |
	created := self integrationFixture.
	manager := self managerForResult: created.
	checkout := created workspace gitrepsDirectory / 'owner/repo'.
	self
		commitFile: 'reviewed.txt'
		contents: 'committed'
		in: checkout.
	request := manager registrations first operationRequestFor: #pushOrigin.
	self assert: request isReady.
	reviewed := request targets first expectedDestination.
	before := self integrationCheckoutSnapshotFor: created.
	refs := manager
			gitRawAt: manager cacheDirectory parent / 'integration.git'
			args: #('show-ref').
	manager
		gitRawAt: checkout
		args: {'config'.
				'url.' , (manager cacheDirectory parent / 'changed.git') fullName
					, '.pushInsteadOf'.
				reviewed first}.
	outcome := request execute.
	self assert: outcome isSuccess not.
	self
		assert: (outcome outcomes first third messageText
				includesSubstring: 'Push destination changed').
	self assert: request targets first expectedDestination equals: reviewed.
	direct := manager
			pushOriginFor: 'owner/repo'
			in: created workspace directory
			manifest: manager defaultManifestPath
			expectedDestination: reviewed.
	self assert: direct isSuccess not.
	self
		assert: (direct failed first at: #value) messageText
		equals: 'Push destination changed after review; no push was run.'.
	self
		assert: (manager
				gitRawAt: manager cacheDirectory parent / 'integration.git'
				args: #('show-ref'))
		equals: refs.
	self assert: (self integrationCheckoutSnapshotFor: created) equals: before.
	^ {request.
		outcome.
		direct}.
]

{ #category : #'examples - contextual push' }
GtGitImageWorktreesExamples >> contextualPushRejectsDuplicates [
	<gtExample>
	| fixture manager request before outcome |
	fixture := self contextualPullBatchFixture.
	manager := fixture manager.
	request := manager branches first operationRequestFor: #pushOrigin.
	self assert: request isReady.
	self
		assert: (request targets
				allSatisfy: [ :target | (request issueFor: target) includesSubstring: 'Duplicate'. ]).
	before := manager
			gitRawAt: manager cacheDirectory parent / 'origin'
			args: #('show-ref').
	outcome := request execute.
	self assert: outcome isSuccess not.
	self assert: outcome completed isEmpty.
	self
		assert: (outcome outcomes first third messageText
				includesSubstring: 'Duplicate selected push destinations').
	self
		assert: (manager gitRawAt: manager cacheDirectory parent / 'origin' args: #('show-ref'))
		equals: before.
	request targets allButFirst do: [ :target | target selected: false. ].
	request validateSelectedTargets: (request targets select: #selected).
	self assert: (request issueFor: request targets first) isEmpty.
	^ {request.
		outcome}.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualPushRetainsOriginalFailureOnCleanupFailure [
	<gtExample>
	| request manager target marker before worktrees outcome child issue pushFailure |
	request := self contextualPushBatchFixture.
	manager := request manager.
	target := request targets first.
	before := request targets
			collect: [ :each | manager gitRawAt: each originUrl asFileReference args: #('show-ref'). ].
	worktrees := manager
			gitRawAt: target registration checkoutDirectory
			args: #('worktree' 'list' '--porcelain' '-z').
	manager
		gitRawAt: target originUrl asFileReference
		args: #('config' 'receive.maxInputSize' '1').
	marker := self lockPushFixtureTemporaryWorktreeFor: target using: manager.
	[ outcome := request execute.
	child := outcome outcomes first third.
	self assert: outcome isSuccess not.
	self assert: outcome isPartial not.
	self assert: child completed isEmpty.
	self
		assert: (outcome outcomes collect: #second) asArray
		equals: #(failed notRun notRun).
	self assert: child failed size equals: 2.
	pushFailure := child failed detect: [ :each | (each at: #phase) = #push. ].
	self assert: (pushFailure at: #value) args first equals: 'push'.
	issue := (child failed detect: [ :each | (each at: #phase) = #cleanup. ])
			at: #value.
	self assert: (issue at: #error) args first equals: 'worktree'.
	self
		assert: (issue at: #temporaryDirectory) fullName
		equals: marker contents trimBoth.
	self assert: ((issue at: #temporaryDirectory) / '.git') isFile.
	self
		assert: (request targets
				collect: [ :each | manager gitRawAt: each originUrl asFileReference args: #('show-ref'). ])
		equals: before. ]
		ensure: [ self
				removeLockedPushFixtureWorktreeAt: marker
				for: target
				using: manager. ].
	self
		assert: (manager
				gitRawAt: target registration checkoutDirectory
				args: #('worktree' 'list' '--porcelain' '-z'))
		equals: worktrees.
	^ outcome.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualPushRetainsPublicationOnCleanupFailure [
	<gtExample>
	| request manager target checkout marker outcome child issue laterBefore worktrees snapshot before index |
	request := self contextualPushBatchFixture.
	manager := request manager.
	target := request targets first.
	checkout := target registration checkoutDirectory.
	laterBefore := request targets allButFirst
			collect: [ :each | manager commitFor: 'refs/heads/main' in: each originUrl asFileReference. ].
	checkout / 'image.txt'
		writeStreamDo: [ :stream | 
			stream
				truncate;
				nextPutAll: 'staged'. ].
	manager gitRawAt: checkout args: #('add' '--' 'image.txt').
	checkout / 'image.txt'
		writeStreamDo: [ :stream | 
			stream
				truncate;
				nextPutAll: 'unstaged'. ].
	checkout / 'untracked.txt'
		writeStreamDo: [ :stream | stream nextPutAll: 'keep'. ].
	index := (manager
			gitTextAt: checkout
			args: #('rev-parse' '--path-format=absolute' '--git-path' 'index'))
			asFileReference.
	snapshot := [ {manager gitRawAt: checkout args: #('symbolic-ref' 'HEAD').
			manager commitFor: 'HEAD' in: checkout.
			index binaryReadStreamDo: [ :stream | stream upToEnd. ].
			manager gitRawAt: checkout args: #('diff' '--cached' '--binary').
			manager gitRawAt: checkout args: #('diff' '--binary').
			manager
				gitRawAt: checkout
				args: #('ls-files' '--others' '--exclude-standard' '-z')}. ].
	before := snapshot value.
	worktrees := manager
			gitRawAt: checkout
			args: #('worktree' 'list' '--porcelain' '-z').
	marker := self lockPushFixtureTemporaryWorktreeFor: target using: manager.
	[ outcome := request execute.
	child := outcome outcomes first third.
	self assert: outcome isSuccess not.
	self assert: outcome isPartial.
	self assert: child isPartial.
	self
		assert: (outcome outcomes collect: #second) asArray
		equals: #(failed notRun notRun).
	self assert: child completed size equals: 1.
	self assert: (child completed first at: #phase) equals: #push.
	self assert: child failed size equals: 1.
	self assert: (child failed first at: #phase) equals: #cleanup.
	issue := child failed first at: #value.
	self assert: (issue at: #error) args first equals: 'worktree'.
	self
		assert: (issue at: #temporaryDirectory) fullName
		equals: marker contents trimBoth.
	self assert: ((issue at: #temporaryDirectory) / '.git') isFile.
	self
		assert: (manager commitFor: 'refs/heads/main' in: target originUrl asFileReference)
		equals: target registration head.
	self
		assert: (request targets allButFirst
				collect: [ :each | manager commitFor: 'refs/heads/main' in: each originUrl asFileReference. ])
		equals: laterBefore.
	self assert: snapshot value equals: before.
	self assert: (checkout / 'untracked.txt') contents equals: 'keep'. ]
		ensure: [ self
				removeLockedPushFixtureWorktreeAt: marker
				for: target
				using: manager. ].
	self
		assert: (manager gitRawAt: checkout args: #('worktree' 'list' '--porcelain' '-z'))
		equals: worktrees.
	^ outcome.
]

{ #category : #'examples - contextual push' }
GtGitImageWorktreesExamples >> contextualPushSelectionAsync [
	<gtExample>
	| request manager omitted before first second changes |
	request := self contextualPushBatchFixture.
	manager := request manager.
	omitted := request targets second.
	before := manager
			commitFor: 'refs/heads/main'
			in: omitted originUrl asFileReference.
	omitted selected: false.
	changes := OrderedCollection new.
	manager announcer
		when: GtGitImageWorktreesChanged
		do: [ :event | changes add: event. ]
		for: changes.
	manager
		withCacheLockDo: [ first := request startWithCompletion: [  ].
			request targets first selected: false.
			second := request
					startWithCompletion: [ self error: 'Duplicate push completion'. ].
			self assert: first == second. ].
	first wait.
	self assert: request result isSuccess.
	self assert: request result outcomes size equals: 2.
	request result outcomes
		do: [ :outcome | 
			self
				assert: (manager
						commitFor: 'refs/heads/main'
						in: outcome first originUrl asFileReference)
				equals: outcome first registration head. ].
	self
		assert: (manager commitFor: 'refs/heads/main' in: omitted originUrl asFileReference)
		equals: before.
	self assert: changes size equals: 1.
	self assert: manager operationResults first == request result.
	request result allWorkspaces
		do: [ :workspace | self assert: workspace manager == manager. ].
	manager announcer unsubscribe: changes.
	^ request.
]

{ #category : #'examples - contextual push' }
GtGitImageWorktreesExamples >> contextualPushTagDefaultPreservesDirtyCheckout [
	<gtExample>
	| fixture manager checkout created request before imageTip mainTip |
	fixture := self tagPinnedPullFixtureForDefault: 'master'.
	manager := fixture manager.
	checkout := manager registrations first checkoutDirectory.
	self
		commitFile: 'push-tag.txt'
		contents: 'tag pin committed history'
		in: checkout.
	imageTip := manager commitFor: 'HEAD' in: checkout.
	mainTip := manager
			commitFor: 'refs/heads/main'
			in: manager cacheDirectory parent / 'integration.git'.
	checkout / 'sample.txt'
		writeStreamDo: [ :stream | 
			stream
				truncate;
				nextPutAll: 'staged'. ].
	manager gitRawAt: checkout args: #('add' '--' 'sample.txt').
	checkout / 'sample.txt'
		writeStreamDo: [ :stream | 
			stream
				truncate;
				nextPutAll: 'unstaged'. ].
	created := GtGitImageWorktreeOperationResult new
			workspace: manager workspaces first;
			yourself.
	before := self integrationCheckoutSnapshotFor: created.
	request := manager registrations first operationRequestFor: #pushOrigin.
	self assert: request isReady.
	self assert: request execute isSuccess.
	self
		assert: (manager
				commitFor: 'refs/heads/master'
				in: manager cacheDirectory parent / 'integration.git')
		equals: imageTip.
	self
		assert: (manager
				commitFor: 'refs/heads/main'
				in: manager cacheDirectory parent / 'integration.git')
		equals: mainTip.
	self assert: (self integrationCheckoutSnapshotFor: created) equals: before.
	self assert: manager manifestEntries first buildRef equals: 'refs/tags/v1'.
	^ request.
]

{ #category : #'examples - contextual push' }
GtGitImageWorktreesExamples >> contextualPushTagDefaults [
	<gtExample>
	^ #('main' 'master' 'release/upstream')
		collect: [ :branch | 
			| fixture request |
			fixture := self tagPinnedPullFixtureForDefault: branch.
			request := fixture manager registrations first
					operationRequestFor: #pushOrigin.
			self assert: request isReady.
			self
				assert: request targets first integrationRef
				equals: 'refs/remotes/origin/' , branch.
			request. ].
]

{ #category : #'examples - contextual push' }
GtGitImageWorktreesExamples >> contextualPushUsesEffectivePushInsteadOf [
	<gtExample>
	| created manager checkout raw destination imageTip before request |
	created := self integrationFixture.
	manager := self managerForResult: created.
	checkout := created workspace gitrepsDirectory / 'owner/repo'.
	raw := manager cacheDirectory parent / 'integration.git'.
	destination := manager cacheDirectory parent / 'push-destination.git'.
	manager
		gitRawAt: raw
		args: {'clone'.
				'--bare'.
				'--no-local'.
				raw fullName.
				destination fullName}.
	manager
		gitRawAt: checkout
		args: {'config'.
				'url.' , destination fullName , '.pushInsteadOf'.
				raw fullName}.
	self
		commitFile: 'effective-push.txt'
		contents: 'effective destination'
		in: checkout.
	imageTip := manager commitFor: 'HEAD' in: checkout.
	before := self integrationCheckoutSnapshotFor: created.
	request := manager registrations first operationRequestFor: #pushOrigin.
	self assert: request isReady.
	self assert: request targets first originUrl equals: destination fullName.
	self assert: request targets first fetchOriginUrl equals: raw fullName.
	self assert: request execute isSuccess.
	self
		assert: (manager commitFor: 'refs/heads/main' in: destination)
		equals: imageTip.
	self assert: (manager commitFor: 'refs/heads/main' in: raw) ~= imageTip.
	self assert: (self integrationCheckoutSnapshotFor: created) equals: before.
	^ request.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualRecreateDetachedCheckout [
	<gtExample>
	| created manager registration request result imageTip |
	created := self integrationFixture.
	manager := self managerForResult: created.
	registration := manager registrations first.
	imageTip := registration head.
	manager gitRawAt: registration checkoutDirectory args: #('checkout' '--detach').
	registration := manager registrations first.
	self assert: registration branch isNil.
	request := registration operationRequestFor: #recreate.
	self assert: request unavailableReason isNil.
	result := request execute.
	self assert: result isSuccess.
	self
		assert: (manager
				gitTextAt: registration checkoutDirectory
				args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/gt-images/image'.
	self
		assert: (manager commitFor: 'HEAD' in: registration checkoutDirectory)
		equals: imageTip.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualRecreateForceRequiresConfirmation [
	<gtExample>
	| created manager registration request before failed scripter memento description alternative originalHead |
	created := self integrationFixture.
	manager := self managerForResult: created.
	registration := manager registrations first.
	originalHead := registration head.
	registration checkoutDirectory / 'sample.txt'
		writeStreamDo: [ :stream | 
			stream
				truncate;
				nextPutAll: 'keep unless forced'. ].
	registration checkoutDirectory / 'untracked.txt'
		writeStreamDo: [ :stream | stream nextPutAll: 'keep unless forced'. ].
	before := self integrationCheckoutSnapshotFor: created.
	request := registration operationRequestFor: #recreate.
	self assert: request force not.
	failed := request execute.
	self assert: failed isSuccess not.
	self assert: (self integrationCheckoutSnapshotFor: created) equals: before.
	self assert: (registration checkoutDirectory / 'untracked.txt') exists.
	request := manager registrations first operationRequestFor: #recreate.
	scripter := BlScripter new.
	scripter
		model: request;
		element: (request gtMagritteFor: GtPhlowView empty) asElement.
	memento := scripter element userData at: GtMagritteViewModel gtMementoSymbol.
	description := request magritteDescription
			detect: [ :each | each accessor selector = #force. ].
	memento write: true using: description.
	alternative := manager cacheDirectory parent / 'confirmed-recreate.tsv'.
	alternative
		writeStreamDo: [ :stream | stream nextPutAll: manager defaultManifest contents. ].
	description := request magritteDescription
			detect: [ :each | each accessor selector = #manifestPath. ].
	memento write: alternative fullName using: description.
	self assert: request force not.
	scripter
		clickStep: [ :step | 
			step
				// (GtMagritteActionElementId new description: request magritteAcceptAction). ].
	self waitUntil: [ request promise notNil. ].
	request promise wait.
	scripter pulseUntilReady.
	self assert: request force.
	self assert: request manifestPath equals: alternative fullName.
	self assert: manager defaultManifestPath ~= request manifestPath.
	self assert: request result isSuccess.
	self
		assert: (manager commitFor: 'HEAD' in: registration checkoutDirectory)
		equals: originalHead.
	self assert: (registration checkoutDirectory / 'untracked.txt') exists not.
	^ scripter.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualRecreateFromRenderedConfirmation [
	<gtExample>
	| created manager request registration scripter commit changes first second |
	created := self integrationFixture.
	manager := self managerForResult: created.
	registration := manager registrations first.
	self
		commitFile: 'retained.txt'
		contents: 'keep image commit'
		in: registration checkoutDirectory.
	commit := manager commitFor: 'HEAD' in: registration checkoutDirectory.
	request := manager registrations first operationRequestFor: #recreate.
	changes := OrderedCollection new.
	manager announcer
		when: GtGitImageWorktreesChanged
		do: [ :event | changes add: event. ]
		for: changes.
	scripter := BlScripter new.
	scripter
		model: request;
		element: (request gtMagritteFor: GtPhlowView empty) asElement.
	manager
		withCacheLockDo: [ scripter
				clickStep: [ :step | 
					step
						// (GtMagritteActionElementId new description: request magritteAcceptAction). ].
			self waitUntil: [ request promise notNil. ].
			first := request promise.
			request repositoryPath: 'stale/editedAfterScheduling'.
			second := request
					startWithCompletion: [ self error: 'Duplicate completion'. ].
			self assert: first == second. ].
	first wait.
	scripter pulseUntilReady.
	self assert: request result isSuccess.
	self
		assert: (manager commitFor: 'HEAD' in: registration checkoutDirectory)
		equals: commit.
	self
		assert: (registration checkoutDirectory / 'retained.txt') contents
		equals: 'keep image commit'.
	self assert: manager operationResults first == request result.
	self assert: request result workspace manager == manager.
	self assert: changes size equals: 1.
	manager announcer unsubscribe: changes.
	^ scripter.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualRecreateMenusOnlyConfirm [
	<gtExample>
	| created manager registration branch workspace host menus spawned request scripter before repositories inspector |
	created := self integrationFixture.
	manager := self managerForResult: created.
	registration := manager registrations first.
	branch := manager branches first.
	workspace := manager workspaces first.
	before := self integrationCheckoutSnapshotFor: created.
	repositories := IceRepository repositories asArray.
	host := BrButton new.
	spawned := OrderedCollection new.
	host when: GtPhlowObjectToSpawn do: [ :event | spawned add: event. ].
	menus := {(branch gtWorktreesFor: GtPhlowView empty)
				contextMenuItemsStencilFromActions
				value: host
				value: registration
				value: 1.
			(workspace gtWorktreesFor: GtPhlowView empty)
				contextMenuItemsStencilFromActions
				value: host
				value: registration
				value: 1}.
	menus
		do: [ :menu | 
			self assert: menu itemsCount equals: 4.
			self
				assert: registration contextualMenuActions third label asString
				equals: 'Recreate one checkout'.
			menu items third action
				value: host
				value: nil
				value: nil. ].
	inspector := registration gtActionRecreateFor: GtPhlowAction new.
	inspector performActionOn: host.
	self assert: inspector label equals: 'Recreate checkout'.
	self assert: spawned size equals: 3.
	spawned
		do: [ :event | 
			self assert: event tool object class equals: GtGitImageWorktreeRecreateOperation.
			self assert: event tool object promise isNil.
			self assert: event tool object force not. ].
	request := spawned first tool object.
	self assert: request manager == manager.
	self assert: request sourceContext ~~ registration.
	self assert: request repositoryPath equals: registration repositoryPath.
	self assert: request imagePath equals: workspace directory fullName.
	self
		assert: request checkoutPath
		equals: registration checkoutDirectory fullName.
	self assert: request manifestPath equals: manager defaultManifestPath.
	self assert: request unavailableReason isNil.
	self assert: request repositoryPathDescription isReadOnly.
	self assert: request imagePathDescription isReadOnly.
	self assert: request checkoutPathDescription isReadOnly.
	scripter := BlScripter new.
	scripter
		model: request;
		element: (request gtMagritteFor: GtPhlowView empty) asElement.
	scripter pulseUntilReady.
	self assert: (self integrationCheckoutSnapshotFor: created) equals: before.
	self assert: IceRepository repositories asArray equals: repositories.
	self assert: manager operationResults isEmpty.
	^ {menus.
		request.
		scripter.
		inspector asElement: [ :button | button. ] withHostElement: host}.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualRecreateMissingCheckoutRefresh [
	<gtExample>
	| created manager registration branch workspace request changes outcome branchView imageView pane scripter |
	created := self integrationFixture.
	manager := self managerForResult: created.
	registration := manager registrations first.
	branch := manager branches first.
	workspace := manager workspaces first.
	registration checkoutDirectory
		moveTo: manager cacheDirectory parent / 'displaced-checkout'.
	registration := manager registrations first.
	self assert: registration exists not.
	self assert: (registration operationUnavailableReasonFor: #recreate) isNil.
	request := registration operationRequestFor: #recreate.
	self assert: request unavailableReason isNil.
	branchView := branch gtWorktreesFor: GtPhlowView empty.
	imageView := workspace gtWorktreesFor: GtPhlowView empty.
	pane := BrVerticalPane new
			matchParent;
			addChild: branchView asElement;
			addChild: imageView asElement;
			yourself.
	scripter := BlScripter new
			model: request;
			element: pane;
			yourself.
	scripter pulseUntilReady.
	changes := OrderedCollection new.
	manager announcer
		when: GtGitImageWorktreesChanged
		do: [ :event | changes add: event. ]
		for: changes.
	outcome := request execute.
	scripter pulseUntilReady.
	self assert: outcome isSuccess.
	self assert: changes size equals: 1.
	self assert: branch currentRegistrations first exists.
	self assert: workspace currentWorktrees first exists.
	self assert: manager operationResults first == outcome.
	manager announcer unsubscribe: changes.
	^ {request.
		scripter.
		branch.
		workspace}.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualRecreateOnlySelectedCheckout [
	<gtExample>
	| created manager registrations selected other request before outcome |
	created := self attachedTwoRepositoryFixture.
	manager := self managerForResult: created.
	registrations := manager registrations.
	selected := registrations first.
	other := registrations second.
	selected checkoutDirectory / 'discard.txt'
		writeStreamDo: [ :stream | stream nextPutAll: 'selected force only'. ].
	other checkoutDirectory / 'keep.txt'
		writeStreamDo: [ :stream | stream nextPutAll: 'unselected must remain'. ].
	before := manager
			gitRawAt: other checkoutDirectory
			args: #('status' '--porcelain' '-z').
	request := selected operationRequestFor: #recreate.
	self assert: request selectedRepositories equals: {selected repositoryPath}.
	request force: true.
	outcome := request execute.
	self assert: outcome isSuccess.
	self assert: (selected checkoutDirectory / 'discard.txt') exists not.
	self
		assert: (other checkoutDirectory / 'keep.txt') contents
		equals: 'unselected must remain'.
	self
		assert: (manager gitRawAt: other checkoutDirectory args: #('status' '--porcelain' '-z'))
		equals: before.
	self
		assert: (manager commitFor: 'HEAD' in: other checkoutDirectory)
		equals: other head.
	self assert: manager registrations size equals: 2.
	^ outcome.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualRecreateRejectsCollisions [
	<gtExample>
	| created manager registration request before central duplicate output result |
	created := self integrationFixture.
	manager := self managerForResult: created.
	registration := manager registrations first.
	request := registration operationRequestFor: #recreate.
	before := self integrationCheckoutSnapshotFor: created.
	central := registration centralDirectory.
	duplicate := central parent / 'collision'.
	output := GtExternalProcessBuilder new
			command: 'cp';
			args: {'-a'.
					'--'.
					central fullName.
					duplicate fullName};
			output.
	self assert: output status isSuccess.
	self assert: (request unavailableReason includesSubstring: 'ambiguous').
	request force: true.
	result := request execute.
	self assert: result isSuccess not.
	self assert: result completed isEmpty.
	self
		assert: ((result failed first at: #value) messageText includesSubstring: 'ambiguous').
	self assert: (self integrationCheckoutSnapshotFor: created) equals: before.
	^ request.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualRecreateRejectsForeignCheckout [
	<gtExample>
	| created manager registration request original source before result |
	created := self integrationFixture.
	manager := self managerForResult: created.
	registration := manager registrations first.
	request := registration operationRequestFor: #recreate.
	original := registration checkoutDirectory fullName asFileReference.
	registration checkoutDirectory
		moveTo: manager cacheDirectory parent / 'displaced-checkout'.
	registration checkoutDirectory: original.
	source := IceGitCliRepository on: manager cacheDirectory parent / 'origin'.
	source
		runGitWithArgs: {'worktree'.
				'add'.
				'--detach'.
				original fullName}.
	before := manager gitRawAt: original args: #('show-ref').
	request force: true.
	result := request execute.
	self assert: result isSuccess not.
	self assert: result completed isEmpty.
	self
		assert: ((result failed first at: #value) messageText
				includesSubstring: 'different repository').
	self assert: (manager gitRawAt: original args: #('show-ref')) equals: before.
	self assert: (registration operationUnavailableReasonFor: #recreate) notNil.
	self assert: (registration contextualMenuActionsFor: #(recreate)) isEmpty.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualRecreateRejectsMissingRelocatedCheckout [
	<gtExample>
	^ self rejectedRelocatedRecreateMissing: true.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualRecreateRejectsRelocatedCheckout [
	<gtExample>
	^ self rejectedRelocatedRecreateMissing: false.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualRecreateRejectsRetargeting [
	<gtExample>
	| created manager registration request before result |
	created := self integrationFixture.
	manager := self managerForResult: created.
	registration := manager registrations first.
	before := self integrationCheckoutSnapshotFor: created.
	request := registration operationRequestFor: #recreate.
	request repositoryPath: 'owner/other'.
	result := request execute.
	self assert: result isSuccess not.
	self
		assert: ((result failed first at: #value) messageText
				includesSubstring: 'target changed').
	request := registration operationRequestFor: #recreate.
	request cachePath: (manager cacheDirectory parent / 'other-cache') fullName.
	result := request execute.
	self assert: result isSuccess not.
	self
		assert: ((result failed first at: #value) messageText includesSubstring: 'does not own').
	self assert: (manager cacheDirectory parent / 'other-cache') exists not.
	self assert: (self integrationCheckoutSnapshotFor: created) equals: before.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualRecreateRejectsStaleRegistration [
	<gtExample>
	| created manager registration request newHead result |
	created := self integrationFixture.
	manager := self managerForResult: created.
	registration := manager registrations first.
	request := registration operationRequestFor: #recreate.
	self
		commitFile: 'newer.txt'
		contents: 'must remain'
		in: registration checkoutDirectory.
	newHead := manager commitFor: 'HEAD' in: registration checkoutDirectory.
	result := request execute.
	self assert: result isSuccess not.
	self assert: result completed isEmpty.
	self
		assert: ((result failed first at: #value) messageText
				includesSubstring: 'registration changed').
	self
		assert: (manager commitFor: 'HEAD' in: registration checkoutDirectory)
		equals: newHead.
	self
		assert: (registration checkoutDirectory / 'newer.txt') contents
		equals: 'must remain'.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualRecreateRelocatedFixture [
	<gtExample>
	| created manager registration canonical relocated request |
	created := self integrationFixture.
	manager := self managerForResult: created.
	registration := manager registrations first.
	canonical := registration checkoutDirectory fullName asFileReference.
	manager gitRawAt: canonical args: #('checkout' '--detach').
	relocated := created workspace gitrepsDirectory / 'other/relocated'.
	relocated parent ensureCreateDirectory.
	manager
		gitRawAt: canonical
		args: {'worktree'.
				'move'.
				canonical fullName.
				relocated fullName}.
	self
		assert: (manager recreate: 'owner/repo' in: created workspace directory) isSuccess.
	canonical / 'sample.txt'
		writeStreamDo: [ :stream | 
			stream
				truncate;
				nextPutAll: 'canonical staged'. ].
	manager gitRawAt: canonical args: #('add' '--' 'sample.txt').
	canonical / 'sample.txt'
		writeStreamDo: [ :stream | 
			stream
				truncate;
				nextPutAll: 'canonical unstaged'. ].
	canonical / 'canonical-dirty.txt'
		writeStreamDo: [ :stream | stream nextPutAll: 'must survive force'. ].
	relocated / 'selected-dirty.txt'
		writeStreamDo: [ :stream | stream nextPutAll: 'selected checkout stays'. ].
	registration := manager registrations
			detect: [ :each | each checkoutDirectory = relocated. ].
	self assert: registration branch isNil.
	self assert: registration isOwnedCheckout.
	request := registration operationRequestFor: #recreate.
	self
		assert: (request unavailableReason includesSubstring: 'relocated checkout').
	^ {created.
		request}.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualRecreateRevalidatesAfterWaiting [
	<gtExample>
	| created manager registration request promise newerHead |
	created := self integrationFixture.
	manager := self managerForResult: created.
	registration := manager registrations first.
	request := registration operationRequestFor: #recreate.
	manager
		withCacheLockDo: [ promise := request startWithCompletion: [  ].
			self waitUntil: [ request isRunning. ].
			self
				commitFile: 'while-waiting.txt'
				contents: 'must remain'
				in: registration checkoutDirectory.
			newerHead := manager commitFor: 'HEAD' in: registration checkoutDirectory. ].
	promise wait.
	self assert: request result isSuccess not.
	self assert: request result completed isEmpty.
	self
		assert: ((request result failed first at: #value) messageText
				includesSubstring: 'registration changed').
	self
		assert: (manager commitFor: 'HEAD' in: registration checkoutDirectory)
		equals: newerHead.
	self
		assert: (registration checkoutDirectory / 'while-waiting.txt') contents
		equals: 'must remain'.
	self assert: manager operationResults first == request result.
	^ request.
]

{ #category : #'examples - contextual operations' }
GtGitImageWorktreesExamples >> contextualRefreshAfterRemoval [
	<gtExample>
	| created manager branch workspace result changes |
	created := self attachedTwoRepositoryFixture.
	manager := self managerForResult: created.
	branch := manager branches first.
	workspace := manager workspaces first.
	changes := OrderedCollection new.
	manager announcer
		when: GtGitImageWorktreesChanged
		do: [ :event | changes add: event. ]
		for: changes.
	result := manager removeFrom: workspace directory.
	self assert: result isSuccess.
	manager rememberOperationResult: result.
	self assert: changes size equals: 1.
	self assert: branch currentRegistrations isEmpty.
	self assert: workspace currentWorktrees isEmpty.
	self assert: branch registrations size equals: 2.
	self assert: workspace worktrees size equals: 2.
	self assert: result workspace worktrees isEmpty.
	self assert: result workspace manager == manager.
	self assert: result workspace manager operationResults first == result.
	manager announcer unsubscribe: changes.
	^ {branch.
		workspace.
		result}.
]

{ #category : #'examples - contextual release' }
GtGitImageWorktreesExamples >> contextualReleaseAliasDetachedAndImageSkips [
	<gtExample>
	| request manager checkout head |
	request := self contextualReleaseFixture.
	manager := request manager.
	checkout := manager registrations first checkoutDirectory.
	head := manager commitFor: 'HEAD' in: checkout.
	manager gitRawAt: checkout args: #('symbolic-ref' 'HEAD' 'refs/heads/master').
	request refreshTargets.
	self assert: (request targets first sixth beginsWith: 'Detach HEAD').
	self assert: request execute isSuccess.
	request refreshTargets.
	self
		assert: (request targets first sixth includesSubstring: 'already detached').
	self assert: request execute skipped size equals: 1.
	manager
		gitRawAt: manager cacheDirectory / 'owner/repo'
		args: {'update-ref'.
				'refs/heads/gt-images/image'.
				head}.
	manager
		gitRawAt: checkout
		args: #('symbolic-ref' 'HEAD' 'refs/heads/gt-images/image').
	request refreshTargets.
	self assert: (request targets first sixth beginsWith: 'Skip image branch').
	self assert: request execute skipped size equals: 1.
	self
		assert: (manager gitTextAt: checkout args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/gt-images/image'.
	^ request.
]

{ #category : #'examples - contextual release' }
GtGitImageWorktreesExamples >> contextualReleaseCentralPreflightBlocksWholePlan [
	<gtExample>
	| manager image central origin request checkouts heads files scripter |
	manager := self twoRepositoryFixture.
	image := manager cacheDirectory parent / 'image'.
	self assert: (manager createIn: image bootstrap: true) isSuccess.
	central := manager cacheDirectory / 'owner/two'.
	origin := manager
			gitTextAt: central
			args: #('config' '--get' 'remote.origin.url').
	checkouts := {image / 'gitreps/owner/one'.
			image / 'gitreps/owner/two'}.
	heads := checkouts collect: [ :each | manager commitFor: 'HEAD' in: each. ].
	files := checkouts collect: [ :each | (each / 'sample.txt') contents. ].
	manager
		gitRawAt: central
		args: #('config' 'remote.origin.url' '/invalid/other-origin').
	request := (manager workspaceIn: image) operationRequestFor: #releaseBootstrap.
	self assert: request unavailableReason notNil.
	self
		assert: (request unavailableReason includesSubstring: 'no transitions will run').
	self assert: (request unavailableReason includesSubstring: 'owner/two').
	self assert: request targets size equals: 2.
	self
		assert: (request targets
				allSatisfy: [ :row | row sixth beginsWith: 'Blocked: no transitions'. ]).
	self
		assert: (request targets
				allSatisfy: [ :row | (row at: 9) = 'No integration setting change'. ]).
	scripter := BlScripter new
			model: request;
			element: (request gtMagritteFor: GtPhlowView empty) asElement;
			yourself.
	scripter pulseUntilReady.
	self assert: request execute isSuccess not.
	self assert: request result completed isEmpty.
	self
		assert: (checkouts collect: [ :each | manager commitFor: 'HEAD' in: each. ])
		equals: heads.
	self
		assert: (checkouts collect: [ :each | (each / 'sample.txt') contents. ])
		equals: files.
	checkouts
		do: [ :each | 
			self
				assert: (manager gitTextAt: each args: #('symbolic-ref' 'HEAD'))
				equals: 'refs/heads/main'. ].
	manager
		gitRawAt: central
		args: {'config'.
				'remote.origin.url'.
				origin}.
	self assert: request execute isSuccess not.
	request refreshTargets.
	self assert: request unavailableReason isNil.
	self assert: request execute isSuccess.
	^ {request.
		scripter}.
]

{ #category : #'examples - contextual release' }
GtGitImageWorktreesExamples >> contextualReleaseCompleteManifestAndSkips [
	<gtExample>
	| manager image origin request |
	manager := self twoRepositoryFixture.
	image := manager cacheDirectory parent / 'image'.
	self assert: (manager createIn: image bootstrap: true) isSuccess.
	manager
		gitRawAt: image / 'gitreps/owner/two'
		args: #('symbolic-ref' 'HEAD' 'refs/heads/unrelated').
	origin := (manager cacheDirectory parent / 'origin') fullName.
	self
		writeManifestFor: manager
		rows: {{'owner/one'.
					origin.
					'refs/remotes/origin/main'}.
				{'owner/two'.
					origin.
					'refs/remotes/origin/main'}.
				{'owner/missing'.
					origin.
					'refs/remotes/origin/main'}}.
	request := (manager workspaceIn: image) operationRequestFor: #releaseBootstrap.
	self assert: request targets size equals: 3.
	self assert: (request targets first sixth beginsWith: 'Detach HEAD').
	self assert: (request targets second sixth beginsWith: 'Skip unrelated branch').
	self
		assert: (request targets third sixth includesSubstring: 'missing or foreign').
	self
		assert: (request targets
				allSatisfy: [ :row | (row at: 9) = 'No integration setting change'. ]).
	self assert: request execute isSuccess.
	self assert: request result skipped size equals: 2.
	self
		assert: (manager
				gitSucceedsAt: image / 'gitreps/owner/one'
				args: #('symbolic-ref' '--quiet' 'HEAD')) not.
	self
		assert: (manager gitTextAt: image / 'gitreps/owner/two' args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/unrelated'.
	self assert: (image / 'gitreps/owner/missing') exists not.
	^ request.
]

{ #category : #'examples - contextual release' }
GtGitImageWorktreesExamples >> contextualReleaseConfigurationRequiresReview [
	<gtExample>
	| request manager original alternative form memento description before action host |
	request := self contextualReleaseFixture.
	manager := request manager.
	original := request manifestPath copy.
	alternative := manager cacheDirectory parent / 'reviewed-alternative.tsv'.
	alternative
		writeStreamDo: [ :stream | stream nextPutAll: manager defaultManifest contents. ].
	form := request contextualFormElement.
	memento := form userData at: GtMagritteViewModel gtMementoSymbol.
	description := request magritteDescription
			detect: [ :each | each accessor selector = #manifestPath. ].
	memento write: alternative fullName using: description.
	self assert: request manifestPath equals: original.
	memento commit.
	self assert: request execute isSuccess not.
	before := request targets.
	action := request gtActionRefreshTargetsFor: GtPhlowAction new.
	host := action asElement: [ :button | button. ] withHostElement: form.
	action performActionOn: host.
	self assert: request targets equals: before.
	self assert: request execute isSuccess.
	^ request.
]

{ #category : #'examples - contextual release' }
GtGitImageWorktreesExamples >> contextualReleaseFixture [
	<gtExample>
	| fixture manager |
	fixture := self createdBootstrap.
	manager := self managerForResult: fixture.
	^ (manager workspaceIn: fixture workspace directory)
		operationRequestFor: #releaseBootstrap.
]

{ #category : #'examples - contextual release' }
GtGitImageWorktreesExamples >> contextualReleaseForeignCheckoutIsSkipped [
	<gtExample>
	| request manager checkout displaced head |
	request := self contextualReleaseFixture.
	manager := request manager.
	checkout := manager registrations first checkoutDirectory.
	displaced := manager cacheDirectory parent / 'displaced-original-checkout'.
	checkout fullName asFileReference moveTo: displaced.
	manager
		gitRawAt: manager cacheDirectory parent
		args: {'clone'.
				'--no-local'.
				(manager cacheDirectory parent / 'origin') fullName.
				checkout fullName}.
	head := manager commitFor: 'HEAD' in: checkout.
	request refreshTargets.
	self assert: request targets size equals: 1.
	self
		assert: (request targets first sixth includesSubstring: 'missing or foreign').
	self assert: request execute isSuccess.
	self assert: request result skipped size equals: 1.
	self assert: request result completed isEmpty.
	self assert: (manager commitFor: 'HEAD' in: checkout) equals: head.
	self
		assert: (manager gitTextAt: checkout args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/main'.
	self assert: (checkout / 'sample.txt') contents equals: 'first' , String lf.
	self assert: displaced exists.
	^ request.
]

{ #category : #'examples - contextual release' }
GtGitImageWorktreesExamples >> contextualReleaseFromRenderedConfirmation [
	<gtExample>
	| request manager checkout central head before scripter first second changes |
	request := self contextualReleaseFixture.
	manager := request manager.
	checkout := manager registrations first checkoutDirectory.
	central := manager cacheDirectory / 'owner/repo'.
	head := manager commitFor: 'HEAD' in: checkout.
	manager
		gitRawAt: central
		args: {'update-ref'.
				'refs/heads/gt-images/image'.
				head}.
	manager
		gitRawAt: central
		args: {'update-ref'.
				'refs/heads/other'.
				head}.
	manager
		gitRawAt: central
		args: #('config' 'branch.gt-images/image.gtIntegrationRef' 'refs/remotes/origin/keep-me').
	checkout / 'sample.txt'
		writeStreamDo: [ :stream | 
			stream
				truncate;
				nextPutAll: 'staged tracked contents'. ].
	manager gitRawAt: checkout args: #('add' '--' 'sample.txt').
	checkout / 'sample.txt'
		writeStreamDo: [ :stream | 
			stream
				truncate;
				nextPutAll: 'unstaged tracked contents'. ].
	checkout / 'untracked.txt'
		writeStreamDo: [ :stream | stream nextPutAll: 'keep me'. ].
	request refreshTargets.
	before := self releasePreservationSnapshotAt: checkout with: manager.
	changes := OrderedCollection new.
	manager announcer
		when: GtGitImageWorktreesChanged
		do: [ :event | changes add: event. ]
		for: changes.
	scripter := BlScripter new
			model: request;
			element: (request gtMagritteFor: GtPhlowView empty) asElement;
			yourself.
	manager
		withCacheLockDo: [ scripter
				clickStep: [ :step | 
					step
						// (GtMagritteActionElementId new description: request magritteAcceptAction). ].
			self waitUntil: [ request promise notNil. ].
			first := request promise.
			request imagePath: 'edited-after-scheduling'.
			second := request
					startWithCompletion: [ self error: 'Duplicate completion'. ].
			self assert: first == second. ].
	first wait.
	scripter pulseUntilReady.
	self assert: request result isSuccess.
	self assert: request result operation equals: #releaseBootstrap.
	self
		assert: (self releasePreservationSnapshotAt: checkout with: manager)
		equals: before.
	self
		assert: (manager gitSucceedsAt: checkout args: #('symbolic-ref' '--quiet' 'HEAD')) not.
	self assert: manager operationResults first == request result.
	self assert: changes size equals: 1.
	manager announcer unsubscribe: changes.
	^ scripter.
]

{ #category : #'examples - contextual release' }
GtGitImageWorktreesExamples >> contextualReleaseIgnoresImageBranchConflicts [
	<gtExample>
	| request manager checkout central head imageTip elsewhere |
	request := self contextualReleaseFixture.
	manager := request manager.
	checkout := manager registrations first checkoutDirectory.
	central := manager cacheDirectory / 'owner/repo'.
	head := manager commitFor: 'HEAD' in: checkout.
	manager
		gitRawAt: central
		args: {'update-ref'.
				'refs/heads/gt-images/image'.
				head}.
	elsewhere := manager cacheDirectory parent / 'occupied-image-branch'.
	manager
		gitRawAt: central
		args: {'worktree'.
				'add'.
				elsewhere fullName.
				'gt-images/image'}.
	self
		commitFile: 'image-only.txt'
		contents: 'unrelated image history'
		in: elsewhere.
	imageTip := manager commitFor: 'HEAD' in: elsewhere.
	self assert: imageTip ~= head.
	request refreshTargets.
	self assert: request unavailableReason isNil.
	self assert: (request targets first sixth beginsWith: 'Detach HEAD').
	self assert: request targets first eighth isNil.
	self
		commitFile: 'image-only-again.txt'
		contents: 'unreviewed unrelated image history'
		in: elsewhere.
	imageTip := manager commitFor: 'HEAD' in: elsewhere.
	self assert: request execute isSuccess.
	self
		assert: (manager gitSucceedsAt: checkout args: #('symbolic-ref' '--quiet' 'HEAD')) not.
	self assert: (manager commitFor: 'HEAD' in: checkout) equals: head.
	self assert: (manager commitFor: 'HEAD' in: elsewhere) equals: imageTip.
	self
		assert: (manager gitTextAt: elsewhere args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/gt-images/image'.
	^ request.
]

{ #category : #'examples - contextual release' }
GtGitImageWorktreesExamples >> contextualReleaseMenusOnlyConfirm [
	<gtExample>
	| request manager workspace host spawned menu scripter |
	request := self contextualReleaseFixture.
	manager := request manager.
	workspace := manager workspaces first.
	host := BrButton new.
	spawned := OrderedCollection new.
	host when: GtPhlowObjectToSpawn do: [ :event | spawned add: event. ].
	menu := (manager gtImagesFor: GtPhlowView empty)
			contextMenuItemsStencilFromActions
			value: host
			value: workspace
			value: 1.
	self assert: menu itemsCount equals: 4.
	menu items second action
		value: host
		value: nil
		value: nil.
	(workspace gtActionReleaseBootstrapFor: GtPhlowAction new)
		performActionOn: host.
	self assert: spawned size equals: 2.
	spawned
		do: [ :event | 
			self assert: event tool object class equals: GtGitImageWorktreeReleaseOperation.
			self assert: event tool object promise isNil.
			self assert: event tool object imagePath equals: workspace directory fullName.
			self
				assert: event tool object manifestPath
				equals: manager defaultManifestPath. ].
	self assert: manager operationResults isEmpty.
	self
		assert: (manager
				gitTextAt: manager registrations first checkoutDirectory
				args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/main'.
	request := spawned first tool object.
	scripter := BlScripter new
			model: request;
			element: (request gtMagritteFor: GtPhlowView empty) asElement;
			yourself.
	scripter pulseUntilReady.
	^ {request.
		scripter.
		menu}.
]

{ #category : #'examples - contextual release' }
GtGitImageWorktreesExamples >> contextualReleaseRefreshCommitsStagedConfiguration [
	<gtExample>
	| request manager alternative form memento description action host original |
	request := self contextualReleaseFixture.
	manager := request manager.
	original := request manifestPath copy.
	alternative := manager cacheDirectory parent / 'staged-attach.tsv'.
	alternative
		writeStreamDo: [ :stream | stream nextPutAll: manager defaultManifest contents. ].
	form := request contextualFormElement.
	memento := form userData at: GtMagritteViewModel gtMementoSymbol.
	description := request magritteDescription
			detect: [ :each | each accessor selector = #manifestPath. ].
	memento write: '' using: description.
	self
		assert: ([ request refreshTargets.
			false. ] on: MAValidationError do: [ :error | true. ]).
	self assert: request manifestPath equals: original.
	self assert: (memento readUsing: description) equals: ''.
	memento write: alternative fullName using: description.
	self assert: request manifestPath equals: original.
	action := request gtActionRefreshTargetsFor: GtPhlowAction new.
	host := action asElement: [ :button | button. ] withHostElement: form.
	action performActionOn: host.
	self assert: request manifestPath equals: alternative fullName.
	self assert: request promise isNil.
	self assert: manager operationResults isEmpty.
	self assert: request execute isSuccess.
	^ request.
]

{ #category : #'examples - contextual release' }
GtGitImageWorktreesExamples >> contextualReleaseRefreshesOpenViews [
	<gtExample>
	| request manager workspace branch roots lists pane scripter |
	request := self contextualReleaseFixture.
	manager := request manager.
	workspace := manager workspaces first.
	branch := manager branches first.
	roots := {(manager gtWorktreesFor: GtPhlowView empty) asElement.
			(manager gtImagesFor: GtPhlowView empty) asElement.
			(branch gtWorktreesFor: GtPhlowView empty) asElement.
			(workspace gtWorktreesFor: GtPhlowView empty) asElement}.
	pane := BrVerticalPane new
			matchParent;
			yourself.
	roots
		do: [ :each | 
			each height: 100.
			pane addChild: each. ].
	scripter := BlScripter new
			model: request;
			element: pane;
			yourself.
	scripter pulseUntilReady.
	lists := roots
			collect: [ :each | 
				(each isKindOf: BrUngroupedList)
					ifTrue: [ each. ]
					ifFalse: [ (each
							allChildrenBreadthFirstSelect: [ :child | child isKindOf: BrUngroupedList. ])
							first. ]. ].
	self assert: lists first items first branch equals: 'refs/heads/main'.
	self assert: lists third items size equals: 1.
	request startWithCompletion: [  ].
	request promise wait.
	self assert: request result isSuccess.
	scripter pulseUntilReady.
	self assert: lists first items isEmpty.
	self assert: lists third items isEmpty.
	self assert: lists fourth items first branch isNil.
	self assert: lists second items first worktrees first branch isNil.
	self assert: manager operationResults first == request result.
	^ {request.
		scripter.
		lists}.
]

{ #category : #'examples - contextual release' }
GtGitImageWorktreesExamples >> contextualReleaseRejectsHeadChangeWhileWaiting [
	<gtExample>
	| request manager checkout promise head |
	request := self contextualReleaseFixture.
	manager := request manager.
	checkout := manager registrations first checkoutDirectory.
	manager
		withCacheLockDo: [ promise := request startWithCompletion: [  ].
			self waitUntil: [ self attachWorkerWaitingFor: manager. ].
			self
				commitFile: 'new-head.txt'
				contents: 'preserve new history'
				in: checkout.
			head := manager commitFor: 'HEAD' in: checkout. ].
	promise wait.
	self assert: request result isSuccess not.
	self assert: request result completed isEmpty.
	self
		assert: ((request result failed first at: #value) messageText
				includesSubstring: 'state changed').
	self assert: (manager commitFor: 'HEAD' in: checkout) equals: head.
	self
		assert: (manager gitTextAt: checkout args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/main'.
	self
		assert: (checkout / 'new-head.txt') contents
		equals: 'preserve new history'.
	^ request.
]

{ #category : #'examples - contextual release' }
GtGitImageWorktreesExamples >> contextualReleaseRejectsManifestChangeWhileWaiting [
	<gtExample>
	| request manager checkout original promise |
	request := self contextualReleaseFixture.
	manager := request manager.
	checkout := manager registrations first checkoutDirectory.
	original := manager defaultManifest contents.
	manager
		withCacheLockDo: [ promise := request startWithCompletion: [  ].
			self waitUntil: [ self attachWorkerWaitingFor: manager. ].
			manager defaultManifest
				writeStreamDo: [ :stream | 
					stream
						nextPutAll: original;
						nextPutAll: '# changed while backend waits';
						lf. ]. ].
	promise wait.
	self assert: request result isSuccess not.
	self assert: request result completed isEmpty.
	self
		assert: ((request result failed first at: #value) messageText
				includesSubstring: 'manifest changed').
	self
		assert: (manager gitTextAt: checkout args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/main'.
	self assert: manager operationResults first == request result.
	^ request.
]

{ #category : #'examples - contextual release' }
GtGitImageWorktreesExamples >> contextualReleaseRejectsParsedManifestRace [
	<gtExample>
	| request manager checkout original changed promise |
	request := self contextualReleaseFixture.
	manager := request manager.
	checkout := manager registrations first checkoutDirectory.
	original := manager defaultManifest contents.
	changed := original
			copyReplaceAll: 'refs/remotes/origin/main'
			with: 'refs/remotes/origin/evil'.
	self assert: changed size equals: original size.
	manager defaultManifest
		writeStreamDo: [ :stream | stream nextPutAll: changed. ].
	manager
		withCacheLockDo: [ promise := request startWithCompletion: [  ].
			self waitUntil: [ self attachWorkerWaitingFor: manager. ].
			manager defaultManifest
				writeStreamDo: [ :stream | stream nextPutAll: original. ]. ].
	promise wait.
	self assert: request result isSuccess not.
	self assert: request result completed isEmpty.
	self assert: manager defaultManifest contents equals: original.
	self
		assert: ((request result failed first at: #value) messageText
				includesSubstring: 'parsed manifest changed').
	self
		assert: (manager gitTextAt: checkout args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/main'.
	^ request.
]

{ #category : #'examples - contextual release' }
GtGitImageWorktreesExamples >> contextualReleaseRejectsRetargeting [
	<gtExample>
	| request manager originalCache originalImage other |
	request := self contextualReleaseFixture.
	manager := request manager.
	originalCache := request cachePath copy.
	originalImage := request imagePath copy.
	other := manager cacheDirectory parent / 'other-image'.
	other ensureCreateDirectory.
	request imagePath: other fullName.
	self assert: request execute isSuccess not.
	request imagePath: originalImage.
	request cachePath: (manager cacheDirectory parent / 'other-cache') fullName.
	self assert: request execute isSuccess not.
	request cachePath: originalCache.
	manager defaultManifest: manager cacheDirectory parent / 'other.tsv'.
	self assert: request execute isSuccess not.
	self
		assert: (manager
				gitTextAt: manager registrations first checkoutDirectory
				args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/main'.
	^ request.
]

{ #category : #'examples - contextual release' }
GtGitImageWorktreesExamples >> contextualReleaseRejectsStateChangeWhileWaiting [
	<gtExample>
	| request manager checkout promise |
	request := self contextualReleaseFixture.
	manager := request manager.
	checkout := manager registrations first checkoutDirectory.
	manager
		withCacheLockDo: [ promise := request startWithCompletion: [  ].
			self waitUntil: [ self attachWorkerWaitingFor: manager. ].
			manager gitRawAt: checkout args: #('symbolic-ref' 'HEAD' 'refs/heads/master'). ].
	promise wait.
	self assert: request result isSuccess not.
	self assert: request result completed isEmpty.
	self
		assert: ((request result failed first at: #value) messageText
				includesSubstring: 'state changed').
	self
		assert: (manager gitTextAt: checkout args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/master'.
	^ request.
]

{ #category : #'examples - contextual release' }
GtGitImageWorktreesExamples >> contextualReleaseRetainsPartialProgress [
	<gtExample>
	| manager image checkout headLock request result heads |
	manager := self twoRepositoryFixture.
	image := manager cacheDirectory parent / 'image'.
	self assert: (manager createIn: image bootstrap: true) isSuccess.
	checkout := image / 'gitreps/owner/two'.
	heads := {'owner/one'.
			'owner/two'}
			collect: [ :path | manager commitFor: 'HEAD' in: image / 'gitreps' / path. ].
	headLock := (manager
			gitTextAt: checkout
			args: #('rev-parse' '--git-path' 'HEAD.lock')) asFileReference.
	headLock
		writeStreamDo: [ :stream | stream nextPutAll: 'fixture lock owned by this example'. ].
	request := (manager workspaceIn: image) operationRequestFor: #releaseBootstrap.
	self
		assert: (request targets allSatisfy: [ :row | row sixth beginsWith: 'Detach HEAD'. ]).
	result := request execute.
	self assert: result isPartial.
	self assert: result completed size equals: 1.
	self assert: result failed size equals: 1.
	self
		assert: (manager
				gitSucceedsAt: image / 'gitreps/owner/one'
				args: #('symbolic-ref' '--quiet' 'HEAD')) not.
	self
		assert: (manager gitTextAt: checkout args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/main'.
	self
		assert: ({'owner/one'.
				'owner/two'}
				collect: [ :path | manager commitFor: 'HEAD' in: image / 'gitreps' / path. ])
		equals: heads.
	self assert: manager operationResults first == result.
	self assert: headLock exists.
	^ result.
]

{ #category : #'examples - contextual release' }
GtGitImageWorktreesExamples >> contextualReleaseSnapshotIndependence [
	<gtExample>
	| request manager checkout rows copy |
	request := self contextualReleaseFixture.
	manager := request manager.
	checkout := manager registrations first checkoutDirectory.
	copy := request copyForExecution.
	rows := request targets.
	rows first first at: 1 put: $X.
	rows first second at: 1 put: $X.
	rows first at: 4 put: 'refs/heads/unreviewed'.
	self assert: request targets first first equals: 'owner/repo'.
	self assert: copy targets first first equals: 'owner/repo'.
	request cachePath at: 1 put: $X.
	request imagePath: 'unreviewed'.
	request manifestPath: 'unreviewed'.
	self assert: copy evaluate isSuccess.
	self
		assert: (manager gitSucceedsAt: checkout args: #('symbolic-ref' '--quiet' 'HEAD')) not.
	^ copy.
]

{ #category : #'examples - contextual release' }
GtGitImageWorktreesExamples >> contextualReleaseUnavailableConfiguration [
	<gtExample>
	| request manager workspace original form |
	request := self contextualReleaseFixture.
	manager := request manager.
	workspace := manager workspaces first.
	original := manager defaultManifest.
	manager defaultManifest: manager cacheDirectory parent / 'missing-manifest.tsv'.
	request := workspace operationRequestFor: #releaseBootstrap.
	self assert: request unavailableReason notNil.
	self assert: request targets isEmpty.
	form := (request gtMagritteFor: GtPhlowView empty) asElement.
	self assert: request execute isSuccess not.
	manager defaultManifest: original.
	request manifestPath: original fullName.
	request refreshTargets.
	self assert: request unavailableReason isNil.
	self assert: request execute isSuccess.
	^ {request.
		form}.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualRemoveEmptySelectionIsSafe [
	<gtExample>
	| request manager before result |
	request := self contextualRemoveFixture.
	manager := request manager.
	before := manager registrations collect: #head.
	request targets do: [ :each | each selected: false. ].
	result := request execute.
	self assert: result isSuccess not.
	self assert: result completed isEmpty.
	self
		assert: ((result failed first at: #value) messageText includesSubstring: 'at least one').
	self assert: (manager registrations collect: #head) equals: before.
	self assert: (manager registrations allSatisfy: #exists).
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualRemoveFixture [
	<gtExample>
	| created manager request |
	created := self attachedTwoRepositoryFixture.
	manager := self managerForResult: created.
	request := manager workspaces first operationRequestFor: #removeImage.
	self assert: request targets size equals: 2.
	self assert: (request targets allSatisfy: #selected).
	self assert: request force not.
	self assert: request deleteBranches not.
	^ request.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualRemoveForceAndBranchDeletion [
	<gtExample>
	| created manager registration request result scripter form memento |
	created := self integrationFixture.
	manager := self managerForResult: created.
	registration := manager registrations first.
	registration checkoutDirectory / 'dirty.txt'
		writeStreamDo: [ :stream | stream nextPutAll: 'dirty'. ].
	request := registration operationRequestFor: #removeImage.
	result := request execute.
	self assert: result isSuccess not.
	self
		assert: (registration checkoutDirectory / 'dirty.txt') contents
		equals: 'dirty'.
	request := registration operationRequestFor: #removeImage.
	form := request contextualFormElement.
	memento := (form
			allChildrenBreadthFirstSelect: [ :each | each userData includesKey: GtMagritteViewModel gtMementoSymbol. ])
			first userData at: GtMagritteViewModel gtMementoSymbol.
	memento write: true using: request forceDescription.
	memento write: true using: request deleteBranchesDescription.
	scripter := BlScripter new
			model: request;
			element: form;
			yourself.
	scripter
		clickStep: [ :step | 
			step
				// (GtMagritteActionElementId new description: request magritteAcceptAction). ].
	self waitUntil: [ request promise notNil. ].
	request promise wait.
	self assert: request result isSuccess.
	self assert: registration checkoutDirectory exists not.
	self
		assert: (manager
				commitFor: 'refs/heads/gt-images/image'
				in: registration centralDirectory) isNil.
	self assert: manager operationResults first == request result.
	^ scripter.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualRemoveMenusOnlyConfirm [
	<gtExample>
	| fixture manager registration workspace branch host spawned menus action request scripter |
	fixture := self contextualRemoveFixture.
	manager := fixture manager.
	workspace := manager workspaces first.
	branch := manager branches first.
	registration := manager registrations first.
	host := BrButton new.
	spawned := OrderedCollection new.
	host when: GtPhlowObjectToSpawn do: [ :event | spawned add: event. ].
	menus := {(manager gtImagesFor: GtPhlowView empty)
				contextMenuItemsStencilFromActions
				value: host
				value: workspace
				value: 1.
			(branch gtWorktreesFor: GtPhlowView empty) contextMenuItemsStencilFromActions
				value: host
				value: registration
				value: 1.
			(workspace gtWorktreesFor: GtPhlowView empty)
				contextMenuItemsStencilFromActions
				value: host
				value: registration
				value: 1}.
	menus
		do: [ :menu | 
			menu items last action
				value: host
				value: nil
				value: nil. ].
	action := registration gtActionRemoveFor: GtPhlowAction new.
	action performActionOn: host.
	self assert: spawned size equals: 4.
	self assert: spawned first tool object targets size equals: 2.
	spawned allButFirst
		do: [ :event | 
			self assert: event tool object targets size equals: 1.
			self
				assert: event tool object targets first registration checkoutDirectory
				equals: registration checkoutDirectory. ].
	spawned
		do: [ :event | 
			self assert: event tool object promise isNil.
			self assert: event tool object result isNil. ].
	self assert: manager registrations size equals: 2.
	self assert: manager operationResults isEmpty.
	request := spawned first tool object.
	scripter := BlScripter new
			model: request;
			element: (request gtMagritteFor: GtPhlowView empty) asElement;
			yourself.
	scripter pulseUntilReady.
	^ {request.
		scripter.
		menus}.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualRemoveRejectsRelocated [
	<gtExample>
	| fixture recreated manager registration request result before |
	fixture := self contextualRecreateRelocatedFixture.
	recreated := fixture first.
	manager := fixture second manager.
	registration := manager registrations detect: [ :each | each branch isNil. ].
	before := self integrationCheckoutSnapshotFor: recreated.
	self assert: (registration operationUnavailableReasonFor: #removeImage) notNil.
	request := registration operationRequestFor: #removeImage.
	self assert: request targets first selected not.
	request targets first selected: true.
	request
		force: true;
		deleteBranches: true.
	result := request execute.
	self assert: result isSuccess not.
	self assert: result completed isEmpty.
	self assert: (self integrationCheckoutSnapshotFor: recreated) equals: before.
	^ request.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualRemoveRejectsStaleAndBroadened [
	<gtExample>
	| fixture manager request other result |
	fixture := self contextualRemoveFixture.
	manager := fixture manager.
	request := manager registrations first operationRequestFor: #removeImage.
	other := GtGitImageWorktreeRemovalTarget new
			registration: manager registrations second;
			prepareWith: manager image: request imagePath;
			yourself.
	request targets: {other}.
	result := request execute.
	self assert: result isSuccess not.
	self
		assert: ((result failed first at: #value) messageText includesSubstring: 'broadened').
	self assert: manager registrations size equals: 2.
	request := manager registrations first operationRequestFor: #removeImage.
	manager
		gitRawAt: request targets first registration checkoutDirectory
		args: #('checkout' '--detach').
	result := request execute.
	self assert: result isSuccess not.
	self assert: result completed isEmpty.
	self assert: (manager registrations allSatisfy: #exists).
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualRemoveRenderedSelection [
	<gtExample>
	| request manager selected other scripter changes branch workspace |
	request := self contextualRemoveFixture.
	manager := request manager.
	branch := manager branches first.
	workspace := manager workspaces first.
	selected := request targets first.
	other := request targets second.
	other selected: false.
	scripter := BlScripter new
			model: request;
			element: (request gtMagritteFor: GtPhlowView empty) asElement;
			yourself.
	changes := OrderedCollection new.
	manager announcer
		when: GtGitImageWorktreesChanged
		do: [ :event | changes add: event. ]
		for: changes.
	scripter
		clickStep: [ :step | 
			step
				// (GtMagritteActionElementId new description: request magritteAcceptAction). ].
	self waitUntil: [ request promise notNil. ].
	request promise wait.
	self assert: request result isSuccess.
	self assert: selected registration checkoutDirectory exists not.
	self assert: other registration checkoutDirectory exists.
	self assert: branch currentRegistrations size equals: 1.
	self assert: workspace currentWorktrees size equals: 1.
	request := manager workspaces first operationRequestFor: #removeImage.
	self assert: request execute isSuccess.
	scripter pulseUntilReady.
	self assert: branch currentRegistrations isEmpty.
	self assert: workspace currentWorktrees isEmpty.
	self assert: manager workspaces isEmpty.
	self assert: changes size equals: 2.
	manager announcer unsubscribe: changes.
	^ scripter.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualRemoveRetainsPartialProgress [
	<gtExample>
	| created manager registration extra request result |
	created := self integrationFixture.
	manager := self managerForResult: created.
	registration := manager registrations first.
	extra := manager cacheDirectory parent / 'extra-image-branch'.
	manager
		gitRawAt: registration centralDirectory
		args: {'worktree'.
				'add'.
				'--force'.
				extra fullName.
				'gt-images/image'}.
	request := registration operationRequestFor: #removeImage.
	request deleteBranches: true.
	result := request execute.
	self assert: result isPartial.
	self assert: registration checkoutDirectory exists not.
	self assert: extra exists.
	self
		assert: (result failed anySatisfy: [ :each | (each at: #phase) = #deleteBranch. ]).
	self
		assert: (manager
				commitFor: 'refs/heads/gt-images/image'
				in: registration centralDirectory) notNil.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> contextualRemoveSingleFreezesSelection [
	<gtExample>
	| fixture manager registration other request first second |
	fixture := self contextualRemoveFixture.
	manager := fixture manager.
	registration := manager registrations first.
	other := manager registrations second.
	request := registration operationRequestFor: #removeImage.
	manager
		withCacheLockDo: [ first := request startWithCompletion: [  ].
			self waitUntil: [ request isRunning. ].
			request targets first selected: false.
			request
				force: true;
				deleteBranches: true.
			second := request
					startWithCompletion: [ self error: 'Duplicate completion'. ].
			self assert: first == second. ].
	first wait.
	self assert: request result isSuccess.
	self assert: registration checkoutDirectory exists not.
	self assert: other checkoutDirectory exists.
	self
		assert: (manager
				commitFor: 'refs/heads/gt-images/image'
				in: registration centralDirectory) notNil.
	self assert: manager registrations size equals: 1.
	self assert: manager operationResults first == request result.
	^ request.
]

{ #category : #'examples - contextual operations' }
GtGitImageWorktreesExamples >> contextualRequests [
	<gtExample>
	| created manager registration first second branch workspace |
	created := self attachedTwoRepositoryFixture.
	manager := self managerForResult: created.
	registration := manager registrations first.
	first := registration operationRequestFor: #recreate.
	second := registration operationRequestFor: #recreate.
	self assert: first ~~ second.
	self assert: first manager == manager.
	self assert: first sourceContext ~~ registration.
	self
		assert: first sourceContext checkoutDirectory
		equals: registration checkoutDirectory.
	self assert: first repositoryPath equals: registration repositoryPath.
	self assert: first selectedRepositories equals: {registration repositoryPath}.
	self assert: first imagePath equals: created workspace directory fullName.
	self assert: first cachePath equals: manager cacheDirectoryPath.
	self assert: first manifestPath equals: manager defaultManifestPath.
	self assert: first force not.
	self assert: first deleteBranches not.
	first repositoryPath: 'another/repository'.
	self assert: second repositoryPath equals: registration repositoryPath.
	branch := manager branches first operationRequestFor: #removeBranch.
	self assert: branch branch equals: 'gt-images/image'.
	workspace := manager workspaces first operationRequestFor: #generate.
	self
		assert: workspace sourcePath
		equals: (created workspace directory / 'gitreps') fullName.
	self assert: workspace basePath equals: manager defaultManifestPath.
	self assert: manager operationResults isEmpty.
	^ second.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> createdAttached [
	<gtExample>
	| manager result image |
	manager := self lifecycleFixture.
	image := manager cacheDirectory parent / 'image'.
	result := manager createIn: image.
	self assert: result isSuccess.
	self assert: result completed size equals: 5.
	self
		assert: (manager
				gitTextAt: image / 'gitreps' / 'owner' / 'repo'
				args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/gt-images/image'.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> createdBootstrap [
	<gtExample>
	| manager result image checkout repository |
	manager := self lifecycleFixture.
	image := manager cacheDirectory parent / 'image'.
	result := manager createIn: image bootstrap: true.
	self assert: result isSuccess.
	self assert: result completed size equals: 2.
	repository := manager cacheDirectory / 'owner' / 'repo'.
	checkout := image / 'gitreps' / 'owner' / 'repo'.
	self
		assert: (manager gitTextAt: checkout args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/main'.
	self
		assert: (manager commitFor: 'refs/heads/master' in: repository)
		equals: (manager commitFor: 'HEAD' in: checkout).
	self
		assert: (manager gitTextAt: repository args: #('config' '--get' 'remote.origin.fetch'))
		equals: '+refs/heads/*:refs/remotes/origin/*'.
	self assert: (checkout / 'sample.txt') contents equals: 'first' , String lf.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> crossProcessLockContention [
	<gtExample>
	| manager ready child entered done worker failure |
	manager := self lifecycleFixture.
	manager cacheDirectory ensureCreateDirectory.
	ready := manager cacheDirectory parent / 'lock-ready'.
	entered := false.
	done := Semaphore new.
	child := GtExternalProcessBuilder new
			command: 'flock';
			args: {'--no-fork'.
					'--exclusive'.
					(manager cacheDirectory / '.build.lock') fullName.
					'tee'.
					ready fullName};
			pipeStdin;
			nullStdout;
			pipeStderr;
			spawn.
	[ child stdin
		nextPutAll: 'ready';
		lf.
	self waitUntil: [ ready exists and: [ ready size > 0. ]. ].
	worker := [ [ manager withCacheLockDo: [ entered := true. ]. ]
			on: Error
			do: [ :error | failure := error. ].
		done signal. ] fork.
	(Delay forMilliseconds: 75) wait.
	self assert: entered not.
	child stdin close.
	self assert: child wait isSuccess.
	self assert: (done waitTimeoutMilliseconds: 5000) not.
	failure ifNotNil: [ failure signal. ].
	self assert: entered. ]
		ensure: [ worker ifNotNil: [ worker isTerminated ifFalse: [ worker terminate. ]. ].
			child isRunning
				ifTrue: [ child kill.
					child wait. ]. ].
	^ manager.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> dirtyCheckoutForce [
	<gtExample>
	| bootstrap manager checkout result before |
	bootstrap := self createdBootstrap.
	manager := self managerForResult: bootstrap.
	checkout := bootstrap workspace gitrepsDirectory / 'owner' / 'repo'.
	checkout / 'sample.txt'
		writeStreamDo: [ :stream | 
			stream
				nextPutAll: 'staged';
				lf. ].
	manager gitRawAt: checkout args: #('add' '--' 'sample.txt').
	checkout / 'untracked.txt'
		writeStreamDo: [ :stream | stream nextPutAll: 'untracked'. ].
	before := manager gitRawAt: checkout args: #('status' '--porcelain' '-z').
	result := manager createIn: bootstrap workspace directory bootstrap: true.
	self assert: result isSuccess not.
	self
		assert: (manager gitRawAt: checkout args: #('status' '--porcelain' '-z'))
		equals: before.
	result := manager
			createIn: bootstrap workspace directory
			manifest: manager defaultManifest
			bootstrap: true
			force: true.
	self assert: result isSuccess.
	self assert: (checkout / 'sample.txt') contents equals: 'first' , String lf.
	self assert: (checkout / 'untracked.txt') exists not.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> discovery [
	<gtExample>
	| root source cache central image checkout missing manager manifest |
	root := (FileLocator temp / self class name / UUID new asString)
			ensureCreateDirectory.
	source := IceGitCliRepository on: (root / 'origin') ensureCreateDirectory.
	source runGitWithArgs: #('init' '--initial-branch=main').
	GtGitImageWorktreeExamples new commit: 'Initial history' in: source.
	cache := (root / 'cache') ensureCreateDirectory.
	central := cache / 'owner' / 'repo'.
	central parent ensureCreateDirectory.
	source
		runGitWithArgs: {'clone'.
				'--bare'.
				source location fullName.
				central fullName}.
	image := (root / ('parent with space' , String lf , 'and newline') / 'image')
			ensureCreateDirectory.
	checkout := image / 'gitreps' / 'owner' / 'repo'.
	(IceGitCliRepository on: central)
		runGitWithArgs: {'worktree'.
				'add'.
				'-b'.
				'gt-images/example'.
				checkout fullName}.
	missing := root / 'missing image' / 'gitreps' / 'owner' / 'repo'.
	(IceGitCliRepository on: central)
		runGitWithArgs: {'worktree'.
				'add'.
				'--detach'.
				missing fullName}.
	missing parent parent parent moveTo: root / 'moved-image'.
	manifest := root / 'manifest.tsv'.
	manifest
		writeStreamDo: [ :stream | 
			stream
				nextPutAll: (String tab
						join: {'owner/repo'.
								source location fullName.
								'refs/tags/v1'}). ].
	manager := GtGitImageWorktrees new
			cacheDirectory: cache;
			defaultManifest: manifest;
			yourself.
	self assert: manager registeredWorktrees size equals: 2.
	self assert: (manager registeredWorktrees count: #exists) equals: 1.
	self
		assert: (manager registeredWorktrees detect: [ :each | each exists not. ]) isRegistered.
	self assert: (manager repositoriesIn: image matching: '^owner/') size equals: 1.
	self
		assert: (manager registeredWorktreesMatching: 'missing image') size
		equals: 1.
	self
		assert: (manager workspaceDirectoriesMatching: 'missing image') size
		equals: 1.
	self assert: manager workspaces size equals: 2.
	^ manager.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> divergedBootstrapBranch [
	<gtExample>
	| bootstrap manager repository origin commit result |
	bootstrap := self createdBootstrap.
	manager := self managerForResult: bootstrap.
	repository := manager cacheDirectory / 'owner' / 'repo'.
	self
		assert: (manager releaseBootstrapIn: bootstrap workspace directory) isSuccess.
	origin := IceGitCliRepository on: manager cacheDirectory parent / 'origin'.
	GtGitImageWorktreeExamples new commit: 'A later source commit' in: origin.
	commit := manager gitTextAt: origin location args: #('rev-parse' 'HEAD').
	manager gitRawAt: repository args: #('fetch' 'origin').
	manager
		gitRawAt: repository
		args: {'update-ref'.
				'refs/heads/main'.
				commit}.
	manager
		gitRawAt: origin location
		args: #('update-ref' 'refs/heads/main' 'refs/tags/v1').
	result := manager
			createIn: manager cacheDirectory parent / 'second'
			bootstrap: true.
	self assert: result isSuccess not.
	self
		assert: ((result failed first at: #value) messageText includesSubstring: 'diverged').
	self
		assert: (manager commitFor: 'refs/heads/main' in: repository)
		equals: commit.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> duplicateImageSelections [
	<gtExample>
	| created manager result |
	created := self createdAttached.
	manager := self managerForResult: created.
	result := manager
			removeFrom: created workspace directory
			repositories: #('owner/repo' 'owner/repo').
	self assert: result isSuccess.
	self assert: result completed size equals: 1.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> endOfLineOnlyCheckout [
	<gtExample>
	| bootstrap manager checkout result bytes |
	bootstrap := self createdBootstrap.
	manager := self managerForResult: bootstrap.
	checkout := bootstrap workspace gitrepsDirectory / 'owner' / 'repo'.
	bytes := ('first' , String crlf) utf8Encoded.
	checkout / 'sample.txt'
		binaryWriteStreamDo: [ :stream | stream nextPutAll: bytes. ].
	result := manager createIn: bootstrap workspace directory bootstrap: true.
	self assert: result isSuccess.
	self
		assert: (checkout / 'sample.txt' binaryReadStreamDo: [ :stream | stream upToEnd. ])
		equals: bytes.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> existingImageRefreshesMetadata [
	<gtExample>
	| result manager checkout |
	result := self createdAttached.
	manager := self managerForResult: result.
	checkout := result workspace gitrepsDirectory / 'owner' / 'repo'.
	manager
		gitRawAt: checkout
		args: #('config' '--unset-all' 'branch.gt-images/image.gtIntegrationRef').
	result := manager attachIn: result workspace directory.
	self assert: result isSuccess.
	self assert: result skipped size equals: 1.
	self
		assert: (manager
				gitTextAt: checkout
				args: #('config' '--get' 'branch.gt-images/image.gtIntegrationRef'))
		equals: 'refs/remotes/origin/main'.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> failedFetchIsNotPublished [
	<gtExample>
	| manager result image |
	manager := self lifecycleFixture.
	self
		writeManifestFor: manager
		rows: {{'owner/repo'.
					(manager cacheDirectory parent / 'missing-origin') fullName.
					'refs/remotes/origin/main'}}.
	image := manager cacheDirectory parent / 'image'.
	result := manager createIn: image.
	self assert: result isSuccess not.
	self assert: result completed isEmpty.
	self assert: (manager cacheDirectory / 'owner' / 'repo') exists not.
	self assert: (manager cacheDirectory / 'owner') children isEmpty.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> fetchPreservesLocalHeads [
	<gtExample>
	| bootstrap manager repository origin previous remote |
	bootstrap := self createdBootstrap.
	manager := self managerForResult: bootstrap.
	repository := manager cacheDirectory / 'owner' / 'repo'.
	previous := manager commitFor: 'refs/heads/main' in: repository.
	origin := IceGitCliRepository on: manager cacheDirectory parent / 'origin'.
	GtGitImageWorktreeExamples new commit: 'New remote history' in: origin.
	manager
		gitRawAt: repository
		args: #('config' '--replace-all' 'remote.origin.fetch' '+refs/heads/*:refs/heads/*').
	manager
		withCacheLockDo: [ manager prepareCacheFor: manager manifestEntries first. ].
	remote := manager commitFor: 'refs/remotes/origin/main' in: repository.
	self assert: remote ~= previous.
	self
		assert: (manager commitFor: 'refs/heads/main' in: repository)
		equals: previous.
	self
		assert: (manager commitFor: 'refs/heads/master' in: repository)
		equals: previous.
	^ manager.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> forceDoesNotOverrideCommit [
	<gtExample>
	| bootstrap manager checkout result commit |
	bootstrap := self createdBootstrap.
	manager := self managerForResult: bootstrap.
	checkout := bootstrap workspace gitrepsDirectory / 'owner' / 'repo'.
	GtGitImageWorktreeExamples new
		commit: 'Local bootstrap change'
		in: (IceGitCliRepository on: checkout).
	commit := manager commitFor: 'HEAD' in: checkout.
	result := manager
			createIn: bootstrap workspace directory
			manifest: manager defaultManifest
			bootstrap: true
			force: true.
	self assert: result isSuccess not.
	self assert: (manager commitFor: 'HEAD' in: checkout) equals: commit.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> forceDoesNotOverrideOwnership [
	<gtExample>
	| bootstrap manager checkout path origin result before |
	bootstrap := self createdBootstrap.
	manager := self managerForResult: bootstrap.
	checkout := bootstrap workspace gitrepsDirectory / 'owner' / 'repo'.
	path := checkout fullName asFileReference.
	checkout moveTo: manager cacheDirectory parent / 'displaced-checkout'.
	origin := manager cacheDirectory parent / 'origin'.
	manager
		gitRawAt: origin
		args: {'worktree'.
				'add'.
				'--detach'.
				path fullName}.
	path / 'foreign.txt'
		writeStreamDo: [ :stream | stream nextPutAll: 'keep foreign files'. ].
	before := manager gitRawAt: path args: #('status' '--porcelain' '-z').
	result := manager
			createIn: bootstrap workspace directory
			manifest: manager defaultManifest
			bootstrap: true
			force: true.
	self assert: result isSuccess not.
	self
		assert: (manager gitRawAt: path args: #('status' '--porcelain' '-z'))
		equals: before.
	self assert: (path / 'foreign.txt') contents equals: 'keep foreign files'.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> foreignCheckout [
	<gtExample>
	| manager entry image source original |
	manager := self discovery.
	entry := manager registrations detect: #exists.
	image := entry checkoutDirectory parent parent parent.
	original := entry checkoutDirectory fullName asFileReference.
	entry checkoutDirectory
		moveTo: manager cacheDirectory parent / 'displaced-checkout'.
	entry checkoutDirectory: original.
	source := IceGitCliRepository on: manager cacheDirectory parent / 'origin'.
	source
		runGitWithArgs: {'worktree'.
				'add'.
				'--detach'.
				original fullName}.
	self assert: entry exists.
	self assert: entry actualCommonDirectory ~= entry centralDirectory.
	self assert: entry isOwnedCheckout not.
	self assert: entry repository == entry.
	self assert: (manager repositoriesIn: image) isEmpty.
	self assert: manager registrations size equals: 2.
	^ entry.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> generatedBranchManifest [
	<gtExample>
	| fixture manager result entries before output origin |
	fixture := self manifestGenerationFixture.
	manager := fixture at: #manager.
	output := fixture at: #output.
	origin := (fixture at: #root) / 'origin with spaces '.
	self link: ((fixture at: #root) / 'origin') fullName to: origin.
	manager
		gitRawAt: (fixture at: #checkout)
		args: {'remote'.
				'set-url'.
				'origin'.
				origin fullName}.
	before := self generationSourceSnapshotFor: fixture.
	result := manager generateManifestFrom: (fixture at: #source) to: output.
	self assert: result isSuccess.
	self assert: result completed size equals: 2.
	entries := manager manifestEntriesFrom: output.
	self assert: entries size equals: 1.
	self assert: entries first repositoryPath equals: 'owner/repo'.
	self assert: entries first originUrl equals: origin fullName.
	self assert: entries first buildRef equals: 'refs/remotes/origin/main'.
	self assert: entries first bootstrapAlias equals: ''.
	self assert: (self generationSourceSnapshotFor: fixture) equals: before.
	self assertNoGenerationStagingFor: output.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> generatedDetachedTagManifest [
	<gtExample>
	| fixture manager checkout result entries |
	fixture := self manifestGenerationFixture.
	manager := fixture at: #manager.
	checkout := fixture at: #checkout.
	manager gitRawAt: checkout args: #('checkout' '--quiet' '--detach' 'HEAD').
	result := manager
			generateManifestFrom: (fixture at: #source)
			to: (fixture at: #output).
	self assert: result isSuccess.
	entries := manager manifestEntriesFrom: (fixture at: #output).
	self assert: entries first buildRef equals: 'refs/tags/v1'.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> generatedLinkedAndOrdinaryManifest [
	<gtExample>
	| fixture manager checkout linked result entries before |
	fixture := self manifestGenerationFixture.
	manager := fixture at: #manager.
	checkout := fixture at: #checkout.
	linked := (fixture at: #source) / 'owner' / 'linked'.
	manager
		gitRawAt: checkout
		args: {'worktree'.
				'add'.
				'--quiet'.
				'--detach'.
				linked fullName.
				'HEAD'}.
	self assert: (linked / '.git') isFile.
	before := self generationSourceSnapshotFor: fixture.
	result := manager
			generateManifestFrom: (fixture at: #source)
			to: (fixture at: #output).
	self assert: result isSuccess.
	entries := manager manifestEntriesFrom: (fixture at: #output).
	self
		assert: (entries collect: #repositoryPath)
		equals: #('owner/linked' 'owner/repo').
	self assert: entries first buildRef equals: 'refs/tags/v1'.
	self assert: entries second buildRef equals: 'refs/remotes/origin/main'.
	self assert: (self generationSourceSnapshotFor: fixture) equals: before.
	^ result.
]

{ #category : #'examples - manifest generation' }
GtGitImageWorktreesExamples >> generatedManifestBaseOverridesMetacelloTag [
	<gtExample>
	| fixture manager output base result entry |
	fixture := self manifestGenerationMetacelloFixture.
	manager := fixture at: #manager.
	output := fixture at: #output.
	base := (fixture at: #root) / 'base-metacello.tsv'.
	base
		writeStreamDo: [ :stream | 
			stream
				nextPutAll: (String tab
						join: {'gt-worktree-examples/manifest-source'.
								'git@github.com:gt-worktree-examples/manifest-source.git'.
								'refs/tags/v1'.
								'retained-alias'});
				lf. ].
	result := manager
			generateManifestFrom: (fixture at: #source)
			to: output
			base: base.
	self assert: result isSuccess.
	entry := (manager manifestEntriesFrom: output) first.
	self assert: entry buildRef equals: 'refs/tags/v1'.
	self assert: entry bootstrapAlias equals: 'retained-alias'.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> generatedManifestFromInstalledImage [
	<gtExample>
	| fixture manager image toolkit local result expected |
	fixture := self manifestGenerationFixture.
	manager := fixture at: #manager.
	image := ((fixture at: #root) / 'installed image') ensureCreateDirectory.
	toolkit := (image / 'glamoroustoolkit') ensureCreateDirectory.
	local := (toolkit / 'pharo-local') ensureCreateDirectory.
	self link: (fixture at: #source) fullName to: local / 'iceberg'.
	expected := nil.
	{image.
		toolkit.
		fixture at: #source}
		do: [ :source | 
			result := manager generateManifestFrom: source to: (fixture at: #output).
			self assert: result isSuccess.
			expected ifNil: [ expected := (fixture at: #output) contents. ].
			self assert: (fixture at: #output) contents equals: expected. ].
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> generatedManifestInsideCheckout [
	<gtExample>
	| fixture manager checkout output result |
	fixture := self manifestGenerationFixture.
	manager := fixture at: #manager.
	checkout := fixture at: #checkout.
	output := checkout / 'manifest.tsv'.
	output writeStreamDo: [ :stream | stream nextPutAll: 'previous manifest'. ].
	result := manager generateManifestFrom: (fixture at: #source) to: output.
	self assert: result isSuccess.
	self
		assert: (manager manifestEntriesFrom: output) first repositoryPath
		equals: 'owner/repo'.
	self assertNoGenerationStagingFor: output.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> generatedManifestPreservesBaseRefAndAlias [
	<gtExample>
	| fixture manager checkout output base result entries |
	fixture := self manifestGenerationFixture.
	manager := fixture at: #manager.
	checkout := fixture at: #checkout.
	output := fixture at: #output.
	base := (fixture at: #root) / 'base.tsv'.
	manager
		gitRawAt: checkout
		args: #('checkout' '--quiet' '-b' 'gt-images/generation-example').
	base
		writeStreamDo: [ :stream | 
			stream
				nextPutAll: (String tab
						join: {'owner/repo'.
								((fixture at: #root) / 'origin') fullName.
								'refs/tags/retained-even-if-not-local'.
								'bootstrap-alias'});
				lf. ].
	result := manager
			generateManifestFrom: (fixture at: #source)
			to: output
			base: base.
	self assert: result isSuccess.
	entries := manager manifestEntriesFrom: output.
	self
		assert: entries first buildRef
		equals: 'refs/tags/retained-even-if-not-local'.
	self assert: entries first bootstrapAlias equals: 'bootstrap-alias'.
	result := manager
			generateManifestFrom: (fixture at: #source)
			to: output
			base: output.
	self assert: result isSuccess.
	self
		assert: (manager manifestEntriesFrom: output) first bootstrapAlias
		equals: 'bootstrap-alias'.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> generatedManifestReplacesOutputSymlink [
	<gtExample>
	| fixture manager output target before result |
	fixture := self manifestGenerationFixture.
	manager := fixture at: #manager.
	output := fixture at: #output.
	target := (fixture at: #root) / 'symlink-target.txt'.
	target writeStreamDo: [ :stream | stream nextPutAll: 'preserve target'. ].
	self link: target fullName to: output.
	self assert: output isSymlink.
	before := self generationSourceSnapshotFor: fixture.
	result := manager generateManifestFrom: (fixture at: #source) to: output.
	self assert: result isSuccess.
	self assert: output isSymlink not.
	self assert: target contents equals: 'preserve target'.
	self
		assert: (manager manifestEntriesFrom: output) first repositoryPath
		equals: 'owner/repo'.
	self assert: (self generationSourceSnapshotFor: fixture) equals: before.
	self assertNoGenerationStagingFor: output.
	^ result.
]

{ #category : #'examples - manifest generation' }
GtGitImageWorktreesExamples >> generatedManifestResolvesMetacelloTag [
	<gtExample>
	| fixture manager checkout output result entries before |
	fixture := self manifestGenerationMetacelloFixture.
	manager := fixture at: #manager.
	checkout := fixture at: #checkout.
	output := fixture at: #output.
	#('git@github.com:gt-worktree-examples/manifest-source.git' 'https://github.com/gt-worktree-examples/manifest-source.git' 'ssh://git@github.com/gt-worktree-examples/manifest-source.git')
		do: [ :origin | 
			manager
				gitRawAt: checkout
				args: {'remote'.
						'set-url'.
						'origin'.
						origin}.
			before := {manager gitRawAt: checkout args: #('show-ref').
					(checkout / '.git' / 'HEAD') contents.
					(checkout / '.git' / 'config') contents.
					checkout / '.git' / 'index'
						binaryReadStreamDo: [ :stream | stream upToEnd. ]}.
			result := manager generateManifestFrom: (fixture at: #source) to: output.
			self assert: result isSuccess.
			entries := manager manifestEntriesFrom: output.
			self assert: entries first buildRef equals: 'refs/tags/v2'.
			self assert: entries first originUrl equals: origin.
			self
				assert: {manager gitRawAt: checkout args: #('show-ref').
						(checkout / '.git' / 'HEAD') contents.
						(checkout / '.git' / 'config') contents.
						checkout / '.git' / 'index'
							binaryReadStreamDo: [ :stream | stream upToEnd. ]}
				equals: before. ].
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> generatedObjectClipboardAlias [
	<gtExample>
	| fixture manager checkout destination result entry base |
	fixture := self manifestGenerationFixture.
	manager := fixture at: #manager.
	checkout := fixture at: #checkout.
	destination := (fixture at: #source) / 'feenkcom' / 'gtoolkit-objectclipboard'.
	destination parent ensureCreateDirectory.
	checkout moveTo: destination.
	result := manager
			generateManifestFrom: (fixture at: #source)
			to: (fixture at: #output).
	self assert: result isSuccess.
	entry := (manager manifestEntriesFrom: (fixture at: #output)) first.
	self assert: entry bootstrapAlias equals: 'master'.
	base := fixture at: #output.
	base
		writeStreamDo: [ :stream | 
			stream
				truncate;
				nextPutAll: (String tab
						join: {entry repositoryPath.
								entry originUrl.
								entry buildRef.
								'retained-alias'});
				lf. ].
	result := manager
			generateManifestFrom: (fixture at: #source)
			to: base
			base: base.
	self assert: result isSuccess.
	self
		assert: (manager manifestEntriesFrom: base) first bootstrapAlias
		equals: 'retained-alias'.
	^ result.
]

{ #category : #private }
GtGitImageWorktreesExamples >> generationSourceSnapshotFor: fixture [
	| manager checkout index |
	manager := fixture at: #manager.
	checkout := fixture at: #checkout.
	index := (manager
			gitTextAt: checkout
			args: #('rev-parse' '--path-format=absolute' '--git-path' 'index'))
			asFileReference.
	^ {manager gitRawAt: checkout args: #('show-ref').
		manager gitRawAt: checkout args: #('symbolic-ref' 'HEAD').
		index binaryReadStreamDo: [ :stream | stream upToEnd. ].
		checkout / '.git' / 'config' binaryReadStreamDo: [ :stream | stream upToEnd. ].
		manager gitRawAt: checkout args: #('worktree' 'list' '--porcelain' '-z')}.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> imageBranchActiveElsewhere [
	<gtExample>
	| bootstrap manager repository result checkout |
	bootstrap := self createdBootstrap.
	manager := self managerForResult: bootstrap.
	repository := manager cacheDirectory / 'owner' / 'repo'.
	checkout := bootstrap workspace gitrepsDirectory / 'owner' / 'repo'.
	manager
		gitRawAt: repository
		args: {'worktree'.
				'add'.
				'-b'.
				'gt-images/image'.
				(manager cacheDirectory parent / 'elsewhere') fullName.
				'HEAD'}.
	result := manager attachIn: bootstrap workspace directory.
	self assert: result isSuccess not.
	self
		assert: ((result failed first at: #value) messageText includesSubstring: 'elsewhere').
	self
		assert: (manager gitTextAt: checkout args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/main'.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> imageBranchConflict [
	<gtExample>
	| bootstrap manager checkout origin commit result |
	bootstrap := self createdBootstrap.
	manager := self managerForResult: bootstrap.
	checkout := bootstrap workspace gitrepsDirectory / 'owner' / 'repo'.
	origin := IceGitCliRepository on: manager cacheDirectory parent / 'origin'.
	GtGitImageWorktreeExamples new commit: 'New upstream' in: origin.
	manager
		withCacheLockDo: [ manager prepareCacheFor: manager manifestEntries first. ].
	commit := manager
			commitFor: 'refs/remotes/origin/main'
			in: manager cacheDirectory / 'owner' / 'repo'.
	manager
		gitRawAt: checkout
		args: {'update-ref'.
				'refs/heads/gt-images/image'.
				commit}.
	result := manager attachIn: bootstrap workspace directory.
	self assert: result isSuccess not.
	self
		assert: ((result failed first at: #value) messageText
				includesSubstring: 'different commit').
	self
		assert: (manager gitTextAt: checkout args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/main'.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> imageRemovalPreflightsAllDirtyCheckouts [
	<gtExample>
	| created manager image dirty result |
	created := self attachedTwoRepositoryFixture.
	manager := self managerForResult: created.
	image := created workspace directory.
	dirty := image / 'gitreps' / 'owner' / 'two' / 'sample.txt'.
	dirty
		writeStreamDo: [ :stream | 
			stream
				truncate;
				nextPutAll: 'dirty';
				lf. ].
	manager gitRawAt: dirty parent args: #('add' '--' 'sample.txt').
	result := manager removeFrom: image.
	self assert: result isSuccess not.
	self assert: result completed isEmpty.
	self assert: (image / 'gitreps' / 'owner' / 'one') isDirectory.
	self assert: (image / 'gitreps' / 'owner' / 'two') isDirectory.
	result := manager
			removeFrom: image
			repositories: #()
			force: true
			deleteBranches: false.
	self assert: result isSuccess.
	self assert: result workspace worktrees isEmpty.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> imageRemovalPreflightsOwnership [
	<gtExample>
	| created manager image checkout original origin before result |
	created := self attachedTwoRepositoryFixture.
	manager := self managerForResult: created.
	image := created workspace directory.
	checkout := image / 'gitreps' / 'owner' / 'two'.
	original := checkout fullName asFileReference.
	checkout moveTo: manager cacheDirectory parent / 'displaced'.
	origin := manager cacheDirectory parent / 'origin'.
	manager
		gitRawAt: origin
		args: {'worktree'.
				'add'.
				'--detach'.
				original fullName}.
	before := manager gitRawAt: original args: #('status' '--porcelain' '-z').
	result := manager
			removeFrom: image
			repositories: #()
			force: true
			deleteBranches: true.
	self assert: result isSuccess not.
	self assert: result completed isEmpty.
	self assert: (image / 'gitreps' / 'owner' / 'one') isDirectory.
	self assert: original isDirectory.
	self
		assert: (manager gitRawAt: original args: #('status' '--porcelain' '-z'))
		equals: before.
	result := manager
			recreate: 'owner/two'
			in: image
			force: true.
	self assert: result isSuccess not.
	self assert: original isDirectory.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> imageRemovalPreservesSymlinkedGitreps [
	<gtExample>
	| manager image actual result |
	manager := self lifecycleFixture.
	image := (manager cacheDirectory parent / 'image') ensureCreateDirectory.
	actual := (manager cacheDirectory parent / 'actual' / 'gitreps')
			ensureCreateDirectory.
	self link: actual fullName to: image / 'gitreps'.
	result := manager createIn: image.
	self assert: result isSuccess.
	result := manager removeFrom: image.
	self assert: result isSuccess.
	self assert: (image / 'gitreps') isSymlink.
	self assert: actual isDirectory.
	self assert: image isDirectory.
	^ result.
]

{ #category : #private }
GtGitImageWorktreesExamples >> integrationCheckoutSnapshotFor: created [
	| manager checkout index |
	manager := self managerForResult: created.
	checkout := created workspace gitrepsDirectory / 'owner/repo'.
	index := (manager
			gitTextAt: checkout
			args: #('rev-parse' '--path-format=absolute' '--git-path' 'index'))
			asFileReference.
	^ {manager gitRawAt: checkout args: #('symbolic-ref' 'HEAD').
		manager commitFor: 'HEAD' in: checkout.
		index binaryReadStreamDo: [ :stream | stream upToEnd. ].
		manager gitRawAt: checkout args: #('diff' '--cached' '--binary').
		manager gitRawAt: checkout args: #('diff' '--binary').
		manager
			gitRawAt: checkout
			args: #('ls-files' '--others' '--exclude-standard' '-z')}.
]

{ #category : #private }
GtGitImageWorktreesExamples >> integrationClassSourceNamed: className value: number [
	^ 'Class {
 #name : #' , className
		, ',
 #superclass : #Object,
 #category : #' , className
		, '
}
{ #category : #accessing }
' , className
		, ' >> value [
 ^ ' , number asString
		, '.
]
'.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> integrationFixture [
	<gtExample>
	^ self integrationFixtureForRef: 'refs/remotes/origin/main'.
]

{ #category : #private }
GtGitImageWorktreesExamples >> integrationFixtureForRef: ref [
	| manager root origin result central |
	manager := self lifecycleFixture.
	root := manager cacheDirectory parent.
	origin := root / 'integration.git'.
	manager
		gitRawAt: root / 'origin'
		args: {'clone'.
				'--bare'.
				'--no-local'.
				(root / 'origin') fullName.
				origin fullName}.
	self
		writeManifestFor: manager
		rows: {{'owner/repo'.
					origin fullName.
					ref}}.
	result := manager createIn: root / 'image'.
	self assert: result isSuccess.
	central := manager cacheDirectory / 'owner' / 'repo'.
	manager gitRawAt: central args: #('config' 'user.name' 'GT Example').
	manager
		gitRawAt: central
		args: #('config' 'user.email' 'gt-example@example.invalid').
	manager gitRawAt: central args: #('config' 'commit.gpgsign' 'false').
	manager gitRawAt: central args: #('config' 'core.hooksPath' '/dev/null').
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> integrationResolutionFallbacks [
	<gtExample>
	| created manager checkout model resolve |
	created := self integrationFixture.
	manager := self managerForResult: created.
	checkout := created workspace gitrepsDirectory / 'owner/repo'.
	model := GtGitRepository
			fromIcebergRepository: (IceGitCliRepository on: checkout).
	resolve := [ model
			integrationRefForImageBranch: 'gt-images/image'
			fallback: 'refs/remotes/origin/manifest'
			ifUnavailable: [ :message | self error: message. ]. ].
	self assert: resolve value equals: 'refs/remotes/origin/main'.
	manager
		gitRawAt: checkout
		args: #('config' '--unset-all' 'branch.gt-images/image.gtIntegrationRef').
	self assert: resolve value equals: 'refs/remotes/origin/manifest'.
	manager
		gitRawAt: checkout
		args: #('config' 'branch.gt-images/image.remote' 'origin').
	manager
		gitRawAt: checkout
		args: #('config' 'branch.gt-images/image.merge' 'refs/heads/tracked').
	self assert: resolve value equals: 'refs/remotes/origin/tracked'.
	manager
		gitRawAt: checkout
		args: #('config' 'branch.gt-images/image.gtIntegrationRef' 'refs/remotes/origin/recorded').
	self assert: resolve value equals: 'refs/remotes/origin/recorded'.
	^ model.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> invalidManifests [
	<gtExample>
	| manager rows |
	manager := GtGitImageWorktrees new.
	rows := #(#('../repo' '/origin' 'refs/tags/v1') #('owner/..' '/origin' 'refs/tags/v1') #('owner/repo' '' 'refs/tags/v1') #('owner/repo' '/origin' 'main') #('owner/repo' '/origin' 'refs/tags/bad..tag') #('owner/repo' '/origin' 'refs/remotes/origin/gt-images/test') #('owner/repo' '/origin' 'refs/tags/v1' 'gt-images/test') #('owner/repo' '/origin' 'refs/tags/v1' 'bad..alias')).
	rows
		do: [ :row | self assertError: [ manager parseManifest: (String tab join: row). ]. ].
	self
		assertError: [ manager
				parseManifest: (String lf
						join: {String tab join: #('owner/repo' '/origin' 'refs/tags/v1').
								String tab join: #('owner/repo' '/origin' 'refs/tags/v2')}). ].
	^ manager.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> invalidRegex [
	<gtExample>
	| manager |
	manager := GtGitImageWorktrees new.
	self
		assertError: [ manager
				filter: #()
				matching: '['
				by: #yourself. ].
	self
		assert: (manager
				filter: #('owner/repo' 'other/repo')
				matching: '^owner/'
				by: #yourself)
		equals: #('owner/repo').
	^ manager.
]

{ #category : #'examples - contextual push' }
GtGitImageWorktreesExamples >> legacyPushUiOpensConfirmation [
	<gtExample>
	| created manager legacy scripter spawned id request |
	created := self integrationFixture.
	manager := self managerForResult: created.
	legacy := manager operationRequestFor: #pushOrigin.
	legacy
		imagePath: created workspace directory fullName;
		repositoryPath: 'owner/repo'.
	spawned := OrderedCollection new.
	scripter := BlScripter new.
	scripter
		model: legacy;
		element: (legacy gtMagritteFor: GtPhlowView empty) asElement.
	scripter element
		when: GtPhlowObjectToSpawn
		do: [ :event | spawned add: event. ].
	self assert: legacy magritteAcceptAction label equals: 'Review push'.
	id := GtMagritteActionElementId new description: legacy magritteAcceptAction.
	scripter clickStep: [ :step | step // id. ].
	scripter pulseUntilReady.
	self assert: spawned size equals: 1.
	request := spawned first tool object.
	self assert: request class equals: GtGitImageWorktreePushOperation.
	self assert: request repositoryPath equals: 'owner/repo'.
	self assert: request isReady.
	self assert: request promise isNil.
	self assert: legacy promise isNil.
	self assert: manager operationResults isEmpty.
	^ {request.
		scripter}.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> lifecycleFixture [
	<gtExample>
	| root origin manifest manager |
	root := (FileLocator temp / self class name / UUID new asString)
			ensureCreateDirectory.
	origin := IceGitCliRepository on: (root / 'origin') ensureCreateDirectory.
	origin runGitWithArgs: #('init' '--initial-branch=main').
	origin location / 'sample.txt'
		writeStreamDo: [ :stream | 
			stream
				nextPutAll: 'first';
				lf. ].
	origin runGitWithArgs: #('add' '--' 'sample.txt').
	GtGitImageWorktreeExamples new commit: 'Initial tracked file' in: origin.
	origin runGitWithArgs: #('tag' 'v1').
	manifest := root / 'manifest.tsv'.
	manifest
		writeStreamDo: [ :stream | 
			stream
				nextPutAll: (String tab
						join: {'owner/repo'.
								origin location fullName.
								'refs/remotes/origin/main'.
								'master'});
				lf. ].
	manager := GtGitImageWorktrees new
			cacheDirectory: root / 'cache';
			defaultManifest: manifest;
			yourself.
	^ manager.
]

{ #category : #fixtures }
GtGitImageWorktreesExamples >> link: target to: aReference [
	| output |
	output := GtExternalProcessBuilder new
			command: 'ln';
			args: {'-s'.
					'--'.
					target.
					aReference fullName};
			output.
	self assert: output status isSuccess.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> lockPushFixtureTemporaryWorktreeFor: target using: manager [
	| hooks hook marker output |
	hooks := (manager cacheDirectory parent / 'locked-push-hooks')
			ensureCreateDirectory.
	marker := manager cacheDirectory parent / 'locked-push-worktree.txt'.
	hook := hooks / 'post-merge'.
	hook
		writeStreamDo: [ :stream | 
			stream
				nextPutAll: (String lf
						join: {'#!/bin/sh'.
								'git worktree lock "$PWD" || exit 1'.
								'printf "%s\n" "$PWD" > "' , marker fullName , '"'.
								''}). ].
	output := GtExternalProcessBuilder new
			command: 'chmod';
			args: {'u+x'.
					hook fullName};
			output.
	self assert: output status isSuccess.
	manager
		gitRawAt: target registration centralDirectory
		args: {'config'.
				'core.hooksPath'.
				hooks fullName}.
	^ marker.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> lockReleasedOnError [
	<gtExample>
	| manager output |
	manager := self lifecycleFixture.
	self
		assertError: [ manager withCacheLockDo: [ self error: 'Expected fixture exception'. ]. ].
	output := GtExternalProcessBuilder new
			command: 'flock';
			args: {'--nonblock'.
					(manager cacheDirectory / '.build.lock') fullName.
					'true'};
			output.
	self assert: output status isSuccess.
	self
		assertError: [ manager acquireCacheLock: -1 using: GtGitImageWorktreeLibC uniqueInstance. ].
	^ manager.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> lockReleasedOnTermination [
	<gtExample>
	| manager entered finish worker output |
	manager := self lifecycleFixture.
	entered := Semaphore new.
	finish := Semaphore new.
	worker := [ manager
			withCacheLockDo: [ entered signal.
				finish wait. ]. ] fork.
	[ self assert: (entered waitTimeoutMilliseconds: 5000) not.
	worker terminate.
	output := GtExternalProcessBuilder new
			command: 'flock';
			args: {'--nonblock'.
					(manager cacheDirectory / '.build.lock') fullName.
					'true'};
			output.
	self assert: output status isSuccess. ]
		ensure: [ worker isTerminated ifFalse: [ worker terminate. ]. ].
	^ manager.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> lockScopeSpansLifecycle [
	<gtExample>
	| manager image created released attached contender |
	manager := self lifecycleFixture.
	image := manager cacheDirectory parent / 'image'.
	manager
		withCacheLockDo: [ created := manager createIn: image bootstrap: true.
			self assert: created isSuccess.
			released := manager releaseBootstrapIn: image.
			self assert: released isSuccess.
			contender := GtExternalProcessBuilder new
					command: 'flock';
					args: {'--nonblock'.
							(manager cacheDirectory / '.build.lock') fullName.
							'true'};
					output.
			self assert: contender status isSuccess not.
			attached := manager attachIn: image.
			self assert: attached isSuccess. ].
	contender := GtExternalProcessBuilder new
			command: 'flock';
			args: {'--nonblock'.
					(manager cacheDirectory / '.build.lock') fullName.
					'true'};
			output.
	self assert: contender status isSuccess.
	^ attached.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> lockScopeSpansOriginOperations [
	<gtExample>
	| created manager image pulled pushed |
	created := self integrationFixture.
	manager := self managerForResult: created.
	image := created workspace directory.
	manager
		withCacheLockDo: [ pulled := manager pullOriginFor: 'owner/repo' in: image.
			pushed := manager pushOriginFor: 'owner/repo' in: image. ].
	self assert: pulled isSuccess.
	self assert: pushed isSuccess.
	^ {pulled.
		pushed}.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> lockScopeSpansRemovalAndRecreation [
	<gtExample>
	| created manager image result output |
	created := self createdAttached.
	manager := self managerForResult: created.
	image := created workspace directory.
	manager
		withCacheLockDo: [ self assert: (manager removeFrom: image) isSuccess.
			output := GtExternalProcessBuilder new
					command: 'flock';
					args: {'--nonblock'.
							(manager cacheDirectory / '.build.lock') fullName.
							'true'};
					output.
			self assert: output status isSuccess not.
			result := manager recreate: 'owner/repo' in: image.
			self assert: result isSuccess.
			output := GtExternalProcessBuilder new
					command: 'flock';
					args: {'--nonblock'.
							(manager cacheDirectory / '.build.lock') fullName.
							'true'};
					output.
			self assert: output status isSuccess not. ].
	output := GtExternalProcessBuilder new
			command: 'flock';
			args: {'--nonblock'.
					(manager cacheDirectory / '.build.lock') fullName.
					'true'};
			output.
	self assert: output status isSuccess.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> lockedRecreationDoesNotReplace [
	<gtExample>
	| created manager image repository checkout result |
	created := self createdAttached.
	manager := self managerForResult: created.
	image := created workspace directory.
	repository := manager cacheDirectory / 'owner' / 'repo'.
	checkout := image / 'gitreps' / 'owner' / 'repo'.
	manager
		gitRawAt: repository
		args: {'worktree'.
				'lock'.
				checkout fullName}.
	result := manager
			recreate: 'owner/repo'
			in: image
			force: true.
	self assert: result isSuccess not.
	self assert: checkout isDirectory.
	self
		assert: (result completed noneSatisfy: [ :each | (each at: #phase) = #recreate. ]).
	self assert: result workspace worktrees size equals: 1.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> lockedRemovalRetainsBranch [
	<gtExample>
	| created manager image repository result |
	created := self createdAttached.
	manager := self managerForResult: created.
	image := created workspace directory.
	repository := manager cacheDirectory / 'owner' / 'repo'.
	manager
		gitRawAt: repository
		args: {'worktree'.
				'lock'.
				(image / 'gitreps' / 'owner' / 'repo') fullName}.
	result := manager
			removeFrom: image
			repositories: #()
			force: true
			deleteBranches: true.
	self assert: result isSuccess not.
	self
		assert: (result skipped anySatisfy: [ :each | (each at: #phase) = #deleteBranch. ]).
	self
		assert: (manager commitFor: 'refs/heads/gt-images/image' in: repository) notNil.
	self assert: (image / 'gitreps' / 'owner' / 'repo') isDirectory.
	^ result.
]

{ #category : #fixtures }
GtGitImageWorktreesExamples >> managerForResult: result [
	^ GtGitImageWorktrees new
		cacheDirectory: result workspace directory parent / 'cache';
		defaultManifest: result workspace directory parent / 'manifest.tsv';
		yourself.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> manifestEntries [
	<gtExample>
	| manager entries |
	manager := GtGitImageWorktrees new.
	entries := manager
			parseManifest: (String lf
					join: {'# Repository manifest'.
							String tab
								join: #('feenkcom/gtoolkit-objectclipboard' 'https://example.invalid/objectclipboard' 'refs/remotes/origin/main' 'master').
							String tab join: #('feenkcom/gtoolkit' '/local/origin' 'refs/tags/v1')}).
	self assert: entries size equals: 2.
	self assert: entries first bootstrapAlias equals: 'master'.
	self assert: entries second buildRef equals: 'refs/tags/v1'.
	^ entries.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> manifestGenerationFixture [
	<gtExample>
	| manager root source checkout output |
	manager := self lifecycleFixture.
	root := manager cacheDirectory parent.
	source := (root / ('source with space' , String lf , 'iceberg'))
			ensureCreateDirectory.
	checkout := source / 'owner' / 'repo'.
	checkout parent ensureCreateDirectory.
	manager
		gitRawAt: root
		args: {'clone'.
				'--quiet'.
				'--no-hardlinks'.
				(root / 'origin') fullName.
				checkout fullName}.
	output := root / ('generated manifest' , String lf , '.tsv').
	^ {#manager -> manager.
		#root -> root.
		#source -> source.
		#checkout -> checkout.
		#output -> output} asDictionary.
]

{ #category : #'examples - manifest generation' }
GtGitImageWorktreesExamples >> manifestGenerationMetacelloFixture [
	<gtExample>
	| manager root source checkout output |
	manager := self lifecycleFixture.
	root := manager cacheDirectory parent.
	source := (root / 'metacello-source') ensureCreateDirectory.
	checkout := source / 'gt-worktree-examples' / 'manifest-source'.
	checkout parent ensureCreateDirectory.
	manager
		gitRawAt: root
		args: {'clone'.
				'--quiet'.
				'--no-hardlinks'.
				(root / 'origin') fullName.
				checkout fullName}.
	manager
		gitRawAt: checkout
		args: #('remote' 'set-url' 'origin' 'git@github.com:gt-worktree-examples/manifest-source.git').
	manager
		gitRawAt: checkout
		args: #('-c' 'user.name=GT Example' '-c' 'user.email=gt-example@example.invalid' 'tag' '--annotate' '--message=Requested tag' 'v2').
	manager gitRawAt: checkout args: #('checkout' '--quiet' '--detach' 'HEAD').
	output := root / 'metacello-manifest.tsv'.
	^ {#manager -> manager.
		#root -> root.
		#source -> source.
		#checkout -> checkout.
		#output -> output} asDictionary.
]

{ #category : #'examples - manifest generation' }
GtGitImageWorktreesExamples >> manifestGenerationMetacelloTagMustMatchHead [
	<gtExample>
	| fixture manager checkout output result |
	fixture := self manifestGenerationMetacelloFixture.
	manager := fixture at: #manager.
	checkout := fixture at: #checkout.
	output := fixture at: #output.
	GtGitImageWorktreeExamples new
		commit: 'Different commit from requested tag'
		in: (IceGitCliRepository on: checkout).
	manager gitRawAt: checkout args: #('tag' 'other-v1').
	manager gitRawAt: checkout args: #('tag' 'other-v2').
	output writeStreamDo: [ :stream | stream nextPutAll: 'keep previous'. ].
	result := manager generateManifestFrom: (fixture at: #source) to: output.
	self assert: result isSuccess not.
	self
		assert: ((result failed first at: #value) messageText includesSubstring: 'matching tags').
	self assert: output contents equals: 'keep previous'.
	self assertNoGenerationStagingFor: output.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> manifestGenerationProtectsGitMetadata [
	<gtExample>
	| fixture manager checkout config before results |
	fixture := self manifestGenerationFixture.
	manager := fixture at: #manager.
	checkout := fixture at: #checkout.
	config := checkout / '.git' / 'config'.
	before := config contents.
	results := {checkout / '.git'.
			config}
			collect: [ :output | 
				| result |
				result := manager generateManifestFrom: (fixture at: #source) to: output.
				self assert: result isSuccess not.
				self assert: result completed isEmpty.
				self
					assert: ((result failed first at: #value) messageText includesSubstring: 'Git metadata').
				self assert: config contents equals: before.
				result. ].
	^ results.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> manifestGenerationProtectsLinkedAndSymlinkedGitMetadata [
	<gtExample>
	| fixture manager root checkout linked gitDirectory commonDirectory ordinaryAlias linkedAlias commonAlias outputs before marker head results |
	fixture := self manifestGenerationFixture.
	manager := fixture at: #manager.
	root := fixture at: #root.
	checkout := fixture at: #checkout.
	linked := (fixture at: #source) / 'owner' / 'linked'.
	manager
		gitRawAt: checkout
		args: {'worktree'.
				'add'.
				'--quiet'.
				'--detach'.
				linked fullName.
				'HEAD'}.
	gitDirectory := (manager
			gitTextAt: linked
			args: #('rev-parse' '--absolute-git-dir')) asFileReference.
	commonDirectory := (manager
			gitTextAt: linked
			args: #('rev-parse' '--path-format=absolute' '--git-common-dir'))
			asFileReference.
	ordinaryAlias := root / 'ordinary-metadata-alias'.
	linkedAlias := root / 'linked-metadata-alias'.
	commonAlias := root / 'common-metadata-alias'.
	self link: (checkout / '.git') fullName to: ordinaryAlias.
	self link: gitDirectory fullName to: linkedAlias.
	self link: commonDirectory fullName to: commonAlias.
	outputs := {linked / '.git'.
			gitDirectory / 'HEAD'.
			commonDirectory / 'config'.
			ordinaryAlias / 'config'.
			linkedAlias / 'HEAD'.
			commonAlias / 'config'}.
	before := self generationSourceSnapshotFor: fixture.
	marker := (linked / '.git') contents.
	head := (gitDirectory / 'HEAD') contents.
	results := outputs
			collect: [ :output | 
				| result |
				result := manager generateManifestFrom: (fixture at: #source) to: output.
				self assert: result isSuccess not.
				self assert: result completed isEmpty.
				self
					assert: ((result failed first at: #value) messageText includesSubstring: 'Git metadata').
				self assert: (self generationSourceSnapshotFor: fixture) equals: before.
				self assert: (linked / '.git') contents equals: marker.
				self assert: (gitDirectory / 'HEAD') contents equals: head.
				self assertNoGenerationStagingFor: output.
				result. ].
	self assert: ordinaryAlias isSymlink.
	self assert: linkedAlias isSymlink.
	self assert: commonAlias isSymlink.
	^ results.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> manifestGenerationPublicationFailureCleansOwnStaging [
	<gtExample>
	| fixture manager output unrelated result before |
	fixture := self manifestGenerationFixture.
	manager := fixture at: #manager.
	output := (fixture at: #output) ensureCreateDirectory.
	output / 'keep.txt'
		writeStreamDo: [ :stream | stream nextPutAll: 'keep directory'. ].
	unrelated := (output parent / ('.' , output basename , '.generate.unrelated'))
			ensureCreateDirectory.
	unrelated / 'keep.txt'
		writeStreamDo: [ :stream | stream nextPutAll: 'unrelated staging'. ].
	before := output parent children collect: #basename.
	result := manager generateManifestFrom: (fixture at: #source) to: output.
	self assert: result isSuccess not.
	self assert: result isPartial.
	self assert: (result failed first at: #phase) equals: #publish.
	self assert: (output / 'keep.txt') contents equals: 'keep directory'.
	self assert: (unrelated / 'keep.txt') contents equals: 'unrelated staging'.
	self
		assert: (output parent children collect: #basename) sorted
		equals: before sorted.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> manifestGenerationRejectsAmbiguousOrMissingTags [
	<gtExample>
	| results |
	results := OrderedCollection new.
	#(true false)
		do: [ :ambiguous | 
			| fixture manager checkout output result |
			fixture := self manifestGenerationFixture.
			manager := fixture at: #manager.
			checkout := fixture at: #checkout.
			output := fixture at: #output.
			manager gitRawAt: checkout args: #('checkout' '--quiet' '--detach' 'HEAD').
			ambiguous
				ifTrue: [ manager
						gitRawAt: checkout
						args: #('-c' 'user.name=GT Example' '-c' 'user.email=gt-example@example.invalid' 'tag' '--annotate' '--message=Another matching tag' 'v2'). ]
				ifFalse: [ GtGitImageWorktreeExamples new
						commit: 'No matching tag'
						in: (IceGitCliRepository on: checkout). ].
			output writeStreamDo: [ :stream | stream nextPutAll: 'keep previous'. ].
			result := manager generateManifestFrom: (fixture at: #source) to: output.
			self assert: result isSuccess not.
			self
				assert: ((result failed first at: #value) messageText includesSubstring: 'matching tags').
			self assert: output contents equals: 'keep previous'.
			self assertNoGenerationStagingFor: output.
			results add: result. ].
	^ results.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> manifestGenerationRejectsChangedOrigin [
	<gtExample>
	| fixture manager output base result |
	fixture := self manifestGenerationFixture.
	manager := fixture at: #manager.
	output := fixture at: #output.
	output writeStreamDo: [ :stream | stream nextPutAll: 'previous output'. ].
	base := (fixture at: #root) / 'base.tsv'.
	base
		writeStreamDo: [ :stream | 
			stream
				nextPutAll: (String tab
						join: {'owner/repo'.
								'/different-origin'.
								'refs/remotes/origin/main'});
				lf. ].
	result := manager
			generateManifestFrom: (fixture at: #source)
			to: output
			base: base.
	self assert: result isSuccess not.
	self assert: result completed isEmpty.
	self
		assert: ((result failed first at: #value) messageText
				includesSubstring: 'Remote changed').
	self assert: output contents equals: 'previous output'.
	self assertNoGenerationStagingFor: output.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> manifestGenerationRejectsEmptySource [
	<gtExample>
	| fixture manager source output result |
	fixture := self manifestGenerationFixture.
	manager := fixture at: #manager.
	source := ((fixture at: #root) / 'empty source') ensureCreateDirectory.
	output := fixture at: #output.
	output writeStreamDo: [ :stream | stream nextPutAll: 'keep previous'. ].
	result := manager generateManifestFrom: source to: output.
	self assert: result isSuccess not.
	self
		assert: ((result failed first at: #value) messageText
				includesSubstring: 'No Git repositories').
	self assert: output contents equals: 'keep previous'.
	self assertNoGenerationStagingFor: output.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> manifestGenerationRejectsFieldDelimiters [
	<gtExample>
	| results |
	results := OrderedCollection new.
	{Character tab.
		Character cr.
		Character lf}
		do: [ :delimiter | 
			| fixture manager checkout output result |
			fixture := self manifestGenerationFixture.
			manager := fixture at: #manager.
			checkout := fixture at: #checkout.
			output := fixture at: #output.
			output writeStreamDo: [ :stream | stream nextPutAll: 'keep previous'. ].
			manager
				gitRawAt: checkout
				args: {'remote'.
						'set-url'.
						'origin'.
						'/origin' , delimiter asString , 'injected'}.
			result := manager generateManifestFrom: (fixture at: #source) to: output.
			self assert: result isSuccess not.
			self
				assert: ((result failed first at: #value) messageText
						includesSubstring: 'Manifest fields').
			self assert: output contents equals: 'keep previous'.
			self assertNoGenerationStagingFor: output.
			results add: result. ].
	self
		assertError: [ GtGitImageWorktrees new
				parseManifest: (String tab
						join: {'owner/repo'.
								'/origin' , Character null asString.
								'refs/remotes/origin/main'}). ].
	^ results.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> manifestGenerationRejectsImageOrMissingOriginBranch [
	<gtExample>
	| results |
	results := OrderedCollection new.
	#(true false)
		do: [ :imageBranch | 
			| fixture manager checkout result |
			fixture := self manifestGenerationFixture.
			manager := fixture at: #manager.
			checkout := fixture at: #checkout.
			imageBranch
				ifTrue: [ manager
						gitRawAt: checkout
						args: #('checkout' '--quiet' '-b' 'gt-images/generation'). ]
				ifFalse: [ manager
						gitRawAt: checkout
						args: #('update-ref' '-d' 'refs/remotes/origin/main'). ].
			result := manager
					generateManifestFrom: (fixture at: #source)
					to: (fixture at: #output).
			self assert: result isSuccess not.
			self assert: (fixture at: #output) exists not.
			self assertNoGenerationStagingFor: (fixture at: #output).
			results add: result. ].
	^ results.
]

{ #category : #'examples - manifest generation' }
GtGitImageWorktreesExamples >> manifestGenerationRejectsUnrelatedMetacelloOrigin [
	<gtExample>
	| fixture manager checkout output results result |
	fixture := self manifestGenerationMetacelloFixture.
	manager := fixture at: #manager.
	checkout := fixture at: #checkout.
	output := fixture at: #output.
	results := OrderedCollection new.
	#('git@gitlab.com:gt-worktree-examples/manifest-source.git' 'git@github.com:another-owner/manifest-source.git' 'git@github.com:gt-worktree-examples/another-repo.git')
		do: [ :origin | 
			manager
				gitRawAt: checkout
				args: {'remote'.
						'set-url'.
						'origin'.
						origin}.
			output writeStreamDo: [ :stream | stream nextPutAll: 'keep previous'. ].
			result := manager generateManifestFrom: (fixture at: #source) to: output.
			self assert: result isSuccess not.
			self
				assert: ((result failed first at: #value) messageText includesSubstring: 'matching tags').
			self assert: output contents equals: 'keep previous'.
			self assertNoGenerationStagingFor: output.
			results add: result. ].
	^ results.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> manifestGenerationValidatesAllBeforePublication [
	<gtExample>
	| fixture manager late output before result |
	fixture := self manifestGenerationFixture.
	manager := fixture at: #manager.
	late := (fixture at: #source) / 'zowner' / 'late'.
	late parent ensureCreateDirectory.
	manager
		gitRawAt: (fixture at: #root)
		args: {'clone'.
				'--quiet'.
				'--no-hardlinks'.
				((fixture at: #root) / 'origin') fullName.
				late fullName}.
	manager gitRawAt: late args: #('remote' 'remove' 'origin').
	output := fixture at: #output.
	output
		writeStreamDo: [ :stream | stream nextPutAll: 'previous complete manifest'. ].
	before := self generationSourceSnapshotFor: fixture.
	result := manager generateManifestFrom: (fixture at: #source) to: output.
	self assert: result isSuccess not.
	self assert: result completed isEmpty.
	self assert: output contents equals: 'previous complete manifest'.
	self assert: (self generationSourceSnapshotFor: fixture) equals: before.
	self assertNoGenerationStagingFor: output.
	^ result.
]

{ #category : #'examples - manifest generation' }
GtGitImageWorktreesExamples >> metacelloTagResolutionEvidence [
	<gtExample>
	| manager requests tag |
	manager := GtGitImageWorktrees new.
	requests := {#Parent -> 'github://owner/repo:release\/v2/src'.
			#OtherParent -> 'github://owner/repo:release\/v2/other'.
			#Unversioned -> 'github://owner/repo/src'.
			#DifferentOwner -> 'github://another/repo:v1/src'.
			#DifferentHost -> 'gitlab://owner/repo:v1/src'}.
	tag := manager
			metacelloTagFor: 'owner/repo'
			matching: #('v1' 'release/v2')
			requests: requests.
	self assert: tag equals: 'release/v2'.
	self
		assert: (manager
				metacelloTagFor: 'owner/repo'
				matching: #('v1' 'v3')
				requests: requests) isNil.
	self
		assert: (manager
				metacelloTagFor: 'unknown/repo'
				matching: #('v1' 'release/v2')
				requests: requests) isNil.
	^ requests.
]

{ #category : #'examples - manifest generation' }
GtGitImageWorktreesExamples >> metacelloTagResolutionRejectsConflictingRequests [
	<gtExample>
	| manager requests error |
	manager := GtGitImageWorktrees new.
	requests := {#Parent -> 'github://owner/repo:v1/src'.
			#OtherParent -> 'github://owner/repo:v2/src'}.
	error := [ manager
			metacelloTagFor: 'owner/repo'
			matching: #('v1' 'v2')
			requests: requests.
		nil. ] on: Error do: [ :exception | exception. ].
	self assert: error notNil.
	self
		assert: (error messageText includesSubstring: 'Conflicting Metacello refs').
	self assert: (error messageText includesSubstring: 'Parent').
	self assert: (error messageText includesSubstring: 'OtherParent').
	self assert: (error messageText includesSubstring: 'base manifest').
	^ error.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> missingSelectionAndInvalidBranch [
	<gtExample>
	| created manager image result |
	created := self createdAttached.
	manager := self managerForResult: created.
	image := created workspace directory.
	result := manager
			removeFrom: image
			repositories: #('owner/repo' 'owner/missing').
	self assert: result isSuccess not.
	self assert: (image / 'gitreps' / 'owner' / 'repo') isDirectory.
	result := manager removeBranch: '-bad'.
	self assert: result isSuccess not.
	result := manager removeBranch: 'missing'.
	self assert: result isSuccess not.
	result := manager recreate: 'owner/missing' in: image.
	self assert: result isSuccess not.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> multiImageBranchRemoval [
	<gtExample>
	| created manager repository first second result |
	created := self createdAttached.
	manager := self managerForResult: created.
	repository := manager cacheDirectory / 'owner' / 'repo'.
	first := created workspace directory fullName asFileReference.
	second := (manager cacheDirectory parent
			/ ('parent space' , String lf , 'newline') / 'second') ensureCreateDirectory.
	manager
		gitRawAt: repository
		args: {'worktree'.
				'add'.
				'--force'.
				(second / 'gitreps' / 'owner' / 'repo') fullName.
				'gt-images/image'}.
	created workspace directory
		moveTo: manager cacheDirectory parent / 'moved-first'.
	result := manager
			removeBranch: 'gt-images/image'
			repositories: nil
			force: false
			deleteBranches: true.
	self assert: result isSuccess.
	self assert: result workspaces size equals: 2.
	self
		assert: (result workspaces
				anySatisfy: [ :each | each directory = first and: [ each exists not. ]. ]).
	self
		assert: (result workspaces
				anySatisfy: [ :each | each directory = second asFileReference and: [ each exists. ]. ]).
	self
		assert: (result workspaces allSatisfy: [ :each | each worktrees isEmpty. ]).
	self assert: (second / 'gitreps') exists not.
	self assert: second isDirectory.
	^ result.
]

{ #category : #fixtures }
GtGitImageWorktreesExamples >> namespaceConflictWithExisting: existingRef buildRef: buildRef alias: alias [
	| created manager image checkout repository commit indexFile indexBefore headBefore statusBefore result stagedBefore |
	created := self createdBootstrap.
	manager := self managerForResult: created.
	image := created workspace directory.
	checkout := image / 'gitreps' / 'owner' / 'repo'.
	repository := manager cacheDirectory / 'owner' / 'repo'.
	commit := manager commitFor: 'HEAD' in: checkout.
	existingRef
		ifNotEmpty: [ manager
				gitRawAt: repository
				args: {'update-ref'.
						existingRef.
						commit}. ].
	self
		writeManifestFor: manager
		rows: {{'owner/repo'.
					(manager cacheDirectory parent / 'origin') fullName.
					buildRef.
					alias}}.
	checkout / 'sample.txt'
		writeStreamDo: [ :stream | 
			stream
				truncate;
				nextPutAll: 'staged';
				lf. ].
	manager gitRawAt: checkout args: #('add' '--' 'sample.txt').
	checkout / 'sample.txt'
		writeStreamDo: [ :stream | 
			stream
				truncate;
				nextPutAll: 'unstaged';
				lf. ].
	checkout / 'untracked.txt'
		writeStreamDo: [ :stream | stream nextPutAll: 'keep untracked'. ].
	indexFile := (manager
			gitTextAt: checkout
			args: #('rev-parse' '--path-format=absolute' '--git-path' 'index'))
			asFileReference.
	statusBefore := manager gitRawAt: checkout args: #('status' '--porcelain' '-z').
	stagedBefore := manager
			gitRawAt: checkout
			args: #('diff' '--cached' '--binary').
	indexBefore := indexFile binaryReadStreamDo: [ :stream | stream upToEnd. ].
	headBefore := manager gitRawAt: checkout args: #('symbolic-ref' 'HEAD').
	result := manager
			recreate: 'owner/repo'
			in: image
			manifest: manager defaultManifest
			force: true.
	self assert: result isSuccess not.
	self
		assert: ((result failed first at: #value) messageText
				includesSubstring: 'Git ref namespace conflict:').
	self
		assert: (result completed
				noneSatisfy: [ :each | #(#remove #recreate) includes: (each at: #phase). ]).
	self assert: checkout isDirectory.
	self assert: (manager commitFor: 'HEAD' in: checkout) equals: commit.
	self
		assert: (manager gitRawAt: checkout args: #('symbolic-ref' 'HEAD'))
		equals: headBefore.
	self
		assert: (indexFile binaryReadStreamDo: [ :stream | stream upToEnd. ])
		equals: indexBefore.
	self
		assert: (manager gitRawAt: checkout args: #('diff' '--cached' '--binary'))
		equals: stagedBefore.
	self assert: (checkout / 'sample.txt') contents equals: 'unstaged' , String lf.
	self assert: (checkout / 'untracked.txt') contents equals: 'keep untracked'.
	self
		assert: (manager gitRawAt: checkout args: #('status' '--porcelain' '-z'))
		equals: statusBefore.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> nonBareCacheRejected [
	<gtExample>
	| manager directory origin result |
	manager := self lifecycleFixture.
	directory := manager cacheDirectory / 'owner' / 'repo'.
	directory parent ensureCreateDirectory.
	origin := manager cacheDirectory parent / 'origin'.
	manager
		gitRawAt: origin
		args: {'clone'.
				origin fullName.
				directory fullName}.
	result := manager createIn: manager cacheDirectory parent / 'image'.
	self assert: result isSuccess not.
	self assert: result completed isEmpty.
	self
		assert: ((result failed first at: #value) messageText includesSubstring: 'Not a bare').
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> normalizedPaths [
	<gtExample>
	| root manager image installed iceberg link unrelated |
	root := (FileLocator temp / self class name / UUID new asString)
			ensureCreateDirectory.
	image := (root / 'image') ensureCreateDirectory.
	installed := (image / 'glamoroustoolkit' / 'pharo-local') ensureCreateDirectory
			parent.
	(image / 'gitreps') ensureCreateDirectory.
	iceberg := installed / 'pharo-local' / 'iceberg'.
	self link: '../../gitreps' to: iceberg.
	link := root / 'image-link'.
	self link: image fullName to: link.
	manager := GtGitImageWorktrees new.
	self assert: (manager normalizedDirectory: link) equals: image asFileReference.
	self
		assert: (manager workspaceIn: installed) directory
		equals: image asFileReference.
	self assert: (manager workspaceIn: link) imageBranch equals: 'gt-images/image'.
	unrelated := (root / 'other' / 'glamoroustoolkit') ensureCreateDirectory.
	self
		assert: (manager workspaceIn: unrelated) directory
		equals: unrelated asFileReference.
	^ manager workspaceIn: installed.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> operationConfigurations [
	<gtExample>
	| manager requests |
	manager := self lifecycleFixture.
	requests := manager operationRequests.
	self
		assert: (requests collect: #operation) asSet
		equals: #(generate create attach releaseBootstrap recreate removeImage removeBranch pullOrigin pushOrigin)
				asSet.
	requests
		do: [ :request | 
			self assert: request manager == manager.
			self assert: request force not.
			self assert: request deleteBranches not.
			self assert: request bootstrap not.
			self assert: request isRunning not.
			self assert: request result isNil.
			self assert: request magritteDescription size equals: request fields size. ].
	self
		assert: (manager operationRequestFor: #removeBranch) requiredFields
		equals: #(cachePath branch).
	self
		assert: (manager operationRequestFor: #generate) requiredFields
		equals: #(sourcePath outputPath).
	self assert: manager operationResults isEmpty.
	^ manager.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> operationDispatchesLifecycle [
	<gtExample>
	| manager image request results |
	manager := self lifecycleFixture.
	image := manager cacheDirectory parent / 'image'.
	results := OrderedCollection new.
	request := self
			operationFor: #create
			manager: manager
			image: image.
	request bootstrap: true.
	results add: request execute.
	#(releaseBootstrap attach recreate removeImage recreate)
		do: [ :operation | 
			request := self
					operationFor: operation
					manager: manager
					image: image.
			results add: request execute. ].
	request := manager operationRequestFor: #removeBranch.
	request
		branch: 'gt-images/image';
		repositorySelection: 'owner/repo'.
	results add: request execute.
	self assert: (results allSatisfy: #isSuccess).
	self assert: manager operationResults size equals: results size.
	self
		assert: (manager
				commitFor: 'refs/heads/gt-images/image'
				in: manager cacheDirectory / 'owner/repo') notNil.
	self assert: (image / 'gitreps' / 'owner' / 'repo') exists not.
	^ manager.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> operationDispatchesPullAndPush [
	<gtExample>
	| created manager image request |
	created := self integrationFixture.
	manager := self managerForResult: created.
	image := created workspace directory.
	self
		advanceIntegrationOriginFor: manager
		file: 'origin.txt'
		contents: 'operation pull'.
	request := self
			operationFor: #pullOrigin
			manager: manager
			image: image.
	self assert: request execute isSuccess.
	self
		assert: (image / 'gitreps' / 'owner' / 'repo' / 'origin.txt') contents
		equals: 'operation pull'.
	self
		commitFile: 'image.txt'
		contents: 'operation push'
		in: image / 'gitreps' / 'owner' / 'repo'.
	request := self
			operationFor: #pushOrigin
			manager: manager
			image: image.
	self assert: request execute isSuccess.
	self
		assert: (manager commitFor: 'HEAD' in: image / 'gitreps' / 'owner' / 'repo')
		equals: (manager
				commitFor: 'refs/heads/main'
				in: manager cacheDirectory parent / 'integration.git').
	self assert: manager operationResults size equals: 2.
	^ request.
]

{ #category : #private }
GtGitImageWorktreesExamples >> operationFor: operation manager: manager image: image [
	^ (manager operationRequestFor: operation)
		imagePath: image fullName;
		repositoryPath: 'owner/repo';
		yourself.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> operationFormsAreReadOnly [
	<gtExample>
	| created manager before forms |
	created := self integrationFixture.
	manager := self managerForResult: created.
	before := self integrationCheckoutSnapshotFor: created.
	forms := manager operationRequests
			collect: [ :request | 
				| scripter buttons |
				scripter := BlScripter new.
				scripter model: request.
				scripter element: (request gtMagritteFor: GtPhlowView empty) asElement.
				buttons := scripter element
						allChildrenBreadthFirstSelect: [ :each | each isKindOf: GtMagritteActionElement. ].
				self
					assert: (buttons
							anySatisfy: [ :button | 
								button label asString
									= (request operation = #pushOrigin
											ifTrue: [ 'Review push'. ]
											ifFalse: [ (#(create generate) includes: request operation)
													ifTrue: [ request operationLabel. ]
													ifFalse: [ 'Run ' , request operationLabel. ]. ]). ]).
				self assert: request result isNil.
				scripter. ].
	self assert: (self integrationCheckoutSnapshotFor: created) equals: before.
	self assert: manager operationResults isEmpty.
	^ forms.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> operationIssuesAreReadOnly [
	<gtExample>
	| manager owned before issues central |
	manager := self discovery.
	owned := manager registrations detect: #exists.
	central := owned centralDirectory.
	manager
		gitRawAt: central
		args: {'worktree'.
				'lock'.
				'--reason'.
				'Fixture lock'.
				owned checkoutDirectory fullName}.
	before := manager
			gitRawAt: central
			args: #('worktree' 'list' '--porcelain' '-z').
	issues := manager issues.
	self
		assert: (issues anySatisfy: [ :each | (each at: #kind) = 'Missing checkout'. ]).
	self
		assert: (issues
				anySatisfy: [ :each | (each at: #kind) = 'Locked' and: [ (each at: #details) = 'Fixture lock'. ]. ]).
	self
		assert: (manager gtIssuesFor: GtPhlowView empty) itemsProviderComputation value size
		equals: issues size.
	self
		assert: (manager gitRawAt: central args: #('worktree' 'list' '--porcelain' '-z'))
		equals: before.
	^ manager.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> operationResultView [
	<gtExample>
	| result view |
	result := self releaseAggregatesFailures.
	view := result gtOperationFor: GtPhlowView empty.
	self assert: view itemsProviderComputation value equals: result records.
	self assert: view columns size equals: 4.
	self assert: result isPartial.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> operationViews [
	<gtExample>
	| manager request result |
	manager := self operationIssuesAreReadOnly.
	request := manager operationRequestFor: #generate.
	result := request execute.
	self assert: result isSuccess not.
	self
		assert: (manager gtResultsFor: GtPhlowView empty) itemsProviderComputation value first
				== result.
	self
		assert: (request gtStatusFor: GtPhlowView empty) itemsProviderComputation value size
		equals: 3.
	self
		assert: (request gtResultFor: GtPhlowView empty) viewSymbol
		equals: #gtOperationFor:.
	^ manager.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> originOperationsRejectAmbiguousTracking [
	<gtExample>
	| created manager checkout before result |
	created := self integrationFixture.
	manager := self managerForResult: created.
	checkout := created workspace gitrepsDirectory / 'owner/repo'.
	manager
		gitRawAt: checkout
		args: #('config' '--unset-all' 'branch.gt-images/image.gtIntegrationRef').
	before := self integrationCheckoutSnapshotFor: created.
	#('upstream' 'origin')
		do: [ :remote | 
			manager
				gitRawAt: checkout
				args: {'config'.
						'--replace-all'.
						'branch.gt-images/image.remote'.
						remote}.
			manager
				gitRawAt: checkout
				args: #('config' '--replace-all' 'branch.gt-images/image.merge' 'refs/heads/main').
			remote = 'origin'
				ifTrue: [ manager
						gitRawAt: checkout
						args: #('config' '--add' 'branch.gt-images/image.merge' 'refs/heads/other'). ].
			{#pullOriginFor:in:.
				#pushOriginFor:in:}
				do: [ :selector | 
					result := manager
							perform: selector
							with: 'owner/repo'
							with: created workspace directory.
					self assert: result isSuccess not.
					self assert: (self integrationCheckoutSnapshotFor: created) equals: before. ]. ].
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> originOperationsRejectForeignCheckout [
	<gtExample>
	| created manager checkout original foreign before result |
	created := self integrationFixture.
	manager := self managerForResult: created.
	checkout := created workspace gitrepsDirectory / 'owner/repo'.
	original := checkout fullName asFileReference.
	checkout moveTo: manager cacheDirectory parent / 'displaced'.
	foreign := manager cacheDirectory parent / 'origin'.
	manager
		gitRawAt: foreign
		args: {'worktree'.
				'add'.
				'--detach'.
				original fullName}.
	before := manager commitFor: 'HEAD' in: original.
	{#pullOriginFor:in:.
		#pushOriginFor:in:}
		do: [ :selector | 
			result := manager
					perform: selector
					with: 'owner/repo'
					with: created workspace directory.
			self assert: result isSuccess not.
			self
				assert: ((result failed first at: #value) messageText
						includesSubstring: 'foreign image checkout').
			self assert: (manager commitFor: 'HEAD' in: original) equals: before. ].
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> originOperationsRejectInvalidDestinations [
	<gtExample>
	| created manager checkout before result |
	created := self integrationFixture.
	manager := self managerForResult: created.
	checkout := created workspace gitrepsDirectory / 'owner/repo'.
	before := self integrationCheckoutSnapshotFor: created.
	#('refs/remotes/origin/HEAD' 'refs/remotes/origin/gt-images/other' 'refs/heads/main' 'refs/remotes/upstream/main' 'refs/remotes/origin/invalid..name')
		do: [ :ref | 
			manager
				gitRawAt: checkout
				args: {'config'.
						'branch.gt-images/image.gtIntegrationRef'.
						ref}.
			{#pullOriginFor:in:.
				#pushOriginFor:in:}
				do: [ :selector | 
					result := manager
							perform: selector
							with: 'owner/repo'
							with: created workspace directory.
					self assert: result isSuccess not.
					self assert: (self integrationCheckoutSnapshotFor: created) equals: before. ]. ].
	manager
		gitRawAt: checkout
		args: #('config' '--replace-all' 'branch.gt-images/image.gtIntegrationRef' 'refs/remotes/origin/main').
	manager
		gitRawAt: checkout
		args: #('config' '--add' 'branch.gt-images/image.gtIntegrationRef' 'refs/remotes/origin/other').
	result := manager pushOriginFor: 'owner/repo' in: created workspace directory.
	self assert: result isSuccess not.
	self assert: (self integrationCheckoutSnapshotFor: created) equals: before.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> originOperationsRejectMissingIntegrationBranch [
	<gtExample>
	| created manager checkout before worktrees result |
	created := self integrationFixture.
	manager := self managerForResult: created.
	checkout := created workspace gitrepsDirectory / 'owner/repo'.
	manager
		gitRawAt: checkout
		args: #('config' 'branch.gt-images/image.gtIntegrationRef' 'refs/remotes/origin/missing').
	before := self integrationCheckoutSnapshotFor: created.
	worktrees := manager
			gitRawAt: checkout
			args: #('worktree' 'list' '--porcelain' '-z').
	{#pullOriginFor:in:.
		#pushOriginFor:in:}
		do: [ :selector | 
			result := manager
					perform: selector
					with: 'owner/repo'
					with: created workspace directory.
			self assert: result isSuccess not.
			self assert: (self integrationCheckoutSnapshotFor: created) equals: before.
			self
				assert: (manager gitRawAt: checkout args: #('worktree' 'list' '--porcelain' '-z'))
				equals: worktrees. ].
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> originOperationsRejectWrongBranch [
	<gtExample>
	| created manager checkout before result |
	created := self integrationFixture.
	manager := self managerForResult: created.
	checkout := created workspace gitrepsDirectory / 'owner/repo'.
	manager gitRawAt: checkout args: #('checkout' '--detach' 'HEAD').
	before := manager commitFor: 'HEAD' in: checkout.
	{#pullOriginFor:in:.
		#pushOriginFor:in:}
		do: [ :selector | 
			result := manager
					perform: selector
					with: 'owner/repo'
					with: created workspace directory.
			self assert: result isSuccess not.
			self assert: (manager commitFor: 'HEAD' in: checkout) equals: before. ].
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> originOperationsUseManifestFallback [
	<gtExample>
	| created manager checkout result |
	created := self integrationFixture.
	manager := self managerForResult: created.
	checkout := created workspace gitrepsDirectory / 'owner/repo'.
	manager
		gitRawAt: checkout
		args: #('config' '--unset-all' 'branch.gt-images/image.gtIntegrationRef').
	self
		advanceIntegrationOriginFor: manager
		file: 'origin.txt'
		contents: 'manifest fallback'.
	result := manager pullOriginFor: 'owner/repo' in: created workspace directory.
	self assert: result isSuccess.
	self assert: (checkout / 'origin.txt') contents equals: 'manifest fallback'.
	self
		commitFile: 'image.txt'
		contents: 'manifest push'
		in: checkout.
	result := manager pushOriginFor: 'owner/repo' in: created workspace directory.
	self assert: result isSuccess.
	self
		assert: (manager commitFor: 'HEAD' in: checkout)
		equals: (manager
				commitFor: 'refs/heads/main'
				in: manager cacheDirectory parent / 'integration.git').
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> ownedCheckoutWithNewlineCentral [
	<gtExample>
	| manager entry central target result |
	manager := self discovery.
	entry := manager registrations detect: #exists.
	central := entry centralDirectory.
	target := manager cacheDirectory parent / ('central' , String lf , 'newline').
	central moveTo: target.
	self link: target fullName to: central.
	result := (IceGitCliRepository on: target)
			runGitWithArgs: {'worktree'.
					'repair'.
					entry checkoutDirectory fullName}.
	self assert: entry isOwnedCheckout.
	self assert: entry actualCommonDirectory equals: target asFileReference.
	self assert: entry repository class equals: GtGitRepository.
	^ entry.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> partialRemovalRefreshesWorkspace [
	<gtExample>
	| created manager image repository result |
	created := self attachedTwoRepositoryFixture.
	manager := self managerForResult: created.
	image := created workspace directory.
	repository := manager cacheDirectory / 'owner' / 'two'.
	manager
		gitRawAt: repository
		args: {'worktree'.
				'lock'.
				(image / 'gitreps' / 'owner' / 'two') fullName}.
	result := manager
			removeFrom: image
			repositories: #()
			force: true
			deleteBranches: true.
	self assert: result isPartial.
	self assert: (image / 'gitreps' / 'owner' / 'one') exists not.
	self assert: (image / 'gitreps' / 'owner' / 'two') isDirectory.
	self
		assert: (manager
				commitFor: 'refs/heads/gt-images/image'
				in: manager cacheDirectory / 'owner' / 'one') isNil.
	self
		assert: (manager commitFor: 'refs/heads/gt-images/image' in: repository) notNil.
	self assert: result workspace worktrees size equals: 1.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> platformGuard [
	<gtExample>
	| factory |
	self assert: self class isSupportedPlatform equals: OSPlatform current isLinux.
	self assert: self class isAbstract equals: self class isSupportedPlatform not.
	factory := GtRrChecksFactory new.
	factory addExampleClass: self class.
	self
		assert: (factory tasks anySatisfy: [ :task | task exampleClassName = self class name. ])
		equals: self class isSupportedPlatform.
	^ factory.
]

{ #category : #'examples - contextual pull' }
GtGitImageWorktreesExamples >> pullDefaultDoesNotChangePushResolution [
	<gtExample>
	| request model reason |
	request := self tagPinnedPullFixtureForDefault: 'main'.
	model := GtGitRepository
			fromIcebergRepository: (IceGitCliRepository on: request targets first registration checkoutDirectory).
	reason := model
			integrationRefForImageBranch: 'gt-images/image'
			fallback: nil
			ifUnavailable: [ :message | message. ].
	self
		assert: reason
		equals: 'No origin integration branch is configured for this image branch.'.
	self
		assert: (model
				pullIntegrationRefForImageBranch: 'gt-images/image'
				fallback: nil
				ifUnavailable: [ :message | self error: message. ])
		equals: 'refs/remotes/origin/main'.
	self
		assert: (model
				pushIntegrationRefForImageBranch: 'gt-images/image'
				fallback: nil
				ifUnavailable: [ :message | self error: message. ])
		equals: 'refs/remotes/origin/main'.
	^ model.
]

{ #category : #'examples - contextual pull' }
GtGitImageWorktreesExamples >> pullDefaultPreservesExplicitPrecedence [
	<gtExample>
	| request manager checkout model resolve message |
	request := self tagPinnedPullFixtureForDefault: 'release/upstream'.
	manager := request manager.
	checkout := request targets first registration checkoutDirectory.
	model := GtGitRepository
			fromIcebergRepository: (IceGitCliRepository on: checkout).
	manager
		gitRawAt: checkout
		args: #('symbolic-ref' '--delete' 'refs/remotes/origin/HEAD').
	resolve := [ model
			pullIntegrationRefForImageBranch: 'gt-images/image'
			fallback: 'refs/remotes/origin/manifest'
			ifUnavailable: [ :reason | self error: reason. ]. ].
	manager
		gitRawAt: checkout
		args: #('config' 'branch.gt-images/image.remote' 'origin').
	manager
		gitRawAt: checkout
		args: #('config' 'branch.gt-images/image.merge' 'refs/heads/tracked').
	manager
		gitRawAt: checkout
		args: #('config' 'branch.gt-images/image.gtIntegrationRef' 'refs/remotes/origin/recorded').
	self assert: resolve value equals: 'refs/remotes/origin/recorded'.
	manager
		gitRawAt: checkout
		args: #('config' 'branch.gt-images/image.gtIntegrationRef' 'refs/remotes/upstream/wrong').
	message := [ resolve value.
		nil. ] on: Error do: [ :error | error messageText. ].
	self
		assert: message
		equals: 'The configured integration ref must name a single non-image branch on origin.'.
	manager
		gitRawAt: checkout
		args: #('config' '--unset-all' 'branch.gt-images/image.gtIntegrationRef').
	self assert: resolve value equals: 'refs/remotes/origin/tracked'.
	manager
		gitRawAt: checkout
		args: #('config' 'branch.gt-images/image.remote' 'upstream').
	message := [ resolve value.
		nil. ] on: Error do: [ :error | error messageText. ].
	self
		assert: message
		equals: 'The image branch must track a single non-image branch on origin.'.
	manager
		gitRawAt: checkout
		args: #('config' '--unset-all' 'branch.gt-images/image.remote').
	manager
		gitRawAt: checkout
		args: #('config' '--unset-all' 'branch.gt-images/image.merge').
	self assert: resolve value equals: 'refs/remotes/origin/manifest'.
	^ model.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> pullOriginConflictRetainsFailure [
	<gtExample>
	| created manager checkout before originTip result |
	created := self integrationFixture.
	manager := self managerForResult: created.
	checkout := created workspace gitrepsDirectory / 'owner/repo'.
	self
		commitFile: 'sample.txt'
		contents: 'image conflict'
		in: checkout.
	originTip := self
			advanceIntegrationOriginFor: manager
			file: 'sample.txt'
			contents: 'origin conflict'.
	before := manager commitFor: 'HEAD' in: checkout.
	result := manager pullOriginFor: 'owner/repo' in: created workspace directory.
	self assert: result isSuccess not.
	self assert: (result failed first at: #value) args first equals: 'merge'.
	self assert: (manager commitFor: 'HEAD' in: checkout) equals: before.
	self
		assert: (manager gitTextAt: checkout args: #('rev-parse' 'MERGE_HEAD'))
		equals: originTip.
	self
		assert: (manager
				commitFor: 'refs/heads/main'
				in: manager cacheDirectory parent / 'integration.git')
		equals: originTip.
	self
		assert: ((manager gitTextAt: checkout args: #('status' '--porcelain'))
				includesSubstring: 'UU sample.txt').
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> pullOriginForRegisteredButUnloadedRepositoryRequiresCleanCheckout [
	<gtExample>
	| created manager checkout repository before result |
	created := self integrationFixture.
	manager := self managerForResult: created.
	checkout := created workspace gitrepsDirectory / 'owner/repo'.
	repository := IceGitCliRepository on: checkout.
	repository name: 'gt-unloaded-integration-example-' , UUID new asString.
	repository workingCopy referenceCommit: repository headCommit.
	repository register.
	[ self assert: repository hasLoadedPackages not.
	checkout / 'untracked.txt'
		writeStreamDo: [ :stream | stream nextPutAll: 'keep'. ].
	before := self integrationCheckoutSnapshotFor: created.
	result := manager pullOriginFor: 'owner/repo' in: created workspace directory.
	self assert: result isSuccess not.
	self
		assert: ((result failed first at: #value) messageText
				includesSubstring: 'clean checkout').
	self assert: (self integrationCheckoutSnapshotFor: created) equals: before. ]
		ensure: [ IceRepository unregisterRepository: repository ifAbsent: [  ]. ].
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> pullOriginRejectsStagedAndEndOfLineChanges [
	<gtExample>
	| results |
	results := OrderedCollection new.
	#(true false)
		do: [ :staged | 
			| created manager checkout before result bytes |
			created := self integrationFixture.
			manager := self managerForResult: created.
			checkout := created workspace gitrepsDirectory / 'owner/repo'.
			bytes := ('first' , String crlf) utf8Encoded.
			checkout / 'sample.txt'
				binaryWriteStreamDo: [ :stream | 
					stream
						truncate;
						nextPutAll: bytes. ].
			staged
				ifTrue: [ manager gitRawAt: checkout args: #('add' '--' 'sample.txt'). ].
			before := self integrationCheckoutSnapshotFor: created.
			result := manager pullOriginFor: 'owner/repo' in: created workspace directory.
			self assert: result isSuccess not.
			self
				assert: ((result failed first at: #value) messageText
						includesSubstring: 'clean checkout').
			self assert: (self integrationCheckoutSnapshotFor: created) equals: before.
			self
				assert: (checkout / 'sample.txt' binaryReadStreamDo: [ :stream | stream upToEnd. ])
				equals: bytes.
			results add: result. ].
	^ results.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> pullOriginRequiresCleanFilesystem [
	<gtExample>
	| created manager checkout before tracked result |
	created := self integrationFixture.
	manager := self managerForResult: created.
	checkout := created workspace gitrepsDirectory / 'owner/repo'.
	self
		advanceIntegrationOriginFor: manager
		file: 'origin.txt'
		contents: 'new upstream'.
	tracked := manager commitFor: 'refs/remotes/origin/main' in: checkout.
	checkout / 'untracked.txt'
		writeStreamDo: [ :stream | stream nextPutAll: 'keep'. ].
	before := self integrationCheckoutSnapshotFor: created.
	result := manager pullOriginFor: 'owner/repo' in: created workspace directory.
	self assert: result isSuccess not.
	self
		assert: ((result failed first at: #value) messageText
				includesSubstring: 'clean checkout').
	self assert: (self integrationCheckoutSnapshotFor: created) equals: before.
	self
		assert: (manager commitFor: 'refs/remotes/origin/main' in: checkout)
		equals: tracked.
	self assert: (checkout / 'untracked.txt') contents equals: 'keep'.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> pulledOriginIntoOtherImage [
	<gtExample>
	| created manager checkout imageTip upstream result parents |
	created := self integrationFixture.
	manager := self managerForResult: created.
	checkout := created workspace gitrepsDirectory / 'owner/repo'.
	self
		commitFile: 'image.txt'
		contents: 'image commit'
		in: checkout.
	imageTip := manager commitFor: 'HEAD' in: checkout.
	upstream := self
			advanceIntegrationOriginFor: manager
			file: 'origin.txt'
			contents: 'upstream commit'.
	result := manager pullOriginFor: 'owner/repo' in: created workspace directory.
	self assert: result isSuccess.
	parents := (manager
			gitTextAt: checkout
			args: #('rev-list' '--parents' '-n' '1' 'HEAD')) substrings allButFirst.
	self
		assert: parents
		equals: {imageTip.
				upstream}.
	self assert: (checkout / 'origin.txt') contents equals: 'upstream commit'.
	self assert: (checkout / 'image.txt') contents equals: 'image commit'.
	self
		assert: (manager
				commitFor: 'refs/heads/main'
				in: manager cacheDirectory parent / 'integration.git')
		equals: upstream.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> pulledOriginThroughRegisteredWorkingCopy [
	<gtExample>
	| created manager checkout repository model upstream result packageName package |
	created := self integrationFixture.
	manager := self managerForResult: created.
	checkout := created workspace gitrepsDirectory / 'owner/repo'.
	packageName := 'GtImageIntegrationExample'
			, (UUID new asString copyReplaceAll: '-' with: '').
	package := PackageOrganizer default ensurePackage: packageName.
	repository := IceGitCliRepository on: checkout.
	repository name: 'gt-integration-example-' , UUID new asString.
	repository register.
	[ self
		commitFile: '.properties'
		contents: '{ #format : #tonel }'
		in: checkout.
	(checkout / packageName) ensureCreateDirectory.
	self
		commitFile: packageName , '/package.st'
		contents: 'Package { #name : #' , packageName , ' }'
		in: checkout.
	repository workingCopy referenceCommit: repository headCommit.
	repository workingCopy addPackageNamed: packageName.
	repository workingCopy markAllPackagesAsClean.
	model := manager
			integrationRepositoryFor: manager manifestEntries first
			workspace: created workspace.
	self assert: model repository == repository.
	self assert: repository hasLoadedPackages.
	upstream := self
			advanceIntegrationOriginFor: manager
			file: 'origin.txt'
			contents: 'registered image merge'.
	result := manager pullOriginFor: 'owner/repo' in: created workspace directory.
	self assert: result isSuccess.
	self
		assert: repository workingCopy referenceCommit id
		equals: (manager commitFor: 'HEAD' in: checkout).
	self
		assert: (manager
				gitTextAt: checkout
				args: {'rev-list'.
						'--count'.
						'HEAD..' , upstream})
		equals: '0'.
	self
		assert: (checkout / 'origin.txt') contents
		equals: 'registered image merge'. ]
		ensure: [ IceRepository unregisterRepository: repository ifAbsent: [  ].
			PackageOrganizer default removePackage: package. ].
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> pulledOriginUpdatesLoadedLepiterDatabase [
	<gtExample>
	| created manager root checkout source page sourceDirectory loaded registry result originTip repository exporter |
	created := self integrationFixture.
	manager := self managerForResult: created.
	root := manager cacheDirectory parent.
	checkout := created workspace gitrepsDirectory / 'owner/repo'.
	source := LeDatabase new.
	page := LePage named: 'Original integration page'.
	page addSnippet: (LeTextSnippet string: 'Original integration text').
	source addPage: page.
	sourceDirectory := root / 'origin' / 'lepiter'.
	exporter := LeLocalStoreExport forJsonV4.
	exporter export: source to: sourceDirectory.
	repository := IceGitCliRepository on: root / 'origin'.
	repository runGitWithArgs: #('add' '--' 'lepiter').
	GtGitImageWorktreeExamples new
		commit: 'Fixture Lepiter database'
		in: repository.
	manager
		gitRawAt: root / 'integration.git'
		args: {'fetch'.
				(root / 'origin') fullName.
				'refs/heads/main:refs/heads/main'}.
	self
		assert: (manager pullOriginFor: 'owner/repo' in: created workspace directory) isSuccess.
	loaded := LeLocalStoreLoad forJsonV4 onlyLoadFrom: checkout / 'lepiter'.
	registry := LeDatabasesRegistry defaultLogicalDatabase.
	registry basicAddDB: loaded.
	[ self
		assert: (manager
				integrationRepositoryFor: manager manifestEntries first
				workspace: created workspace) hasDatabase.
	self
		assert: (IceRepository repositories
				noneSatisfy: [ :each | each isGitCliRepository and: [ each location = checkout. ]. ]).
	page title: 'Updated integration page'.
	exporter export.
	repository runGitWithArgs: #('add' '--' 'lepiter').
	GtGitImageWorktreeExamples new
		commit: 'Update fixture Lepiter page'
		in: repository.
	manager
		gitRawAt: root / 'integration.git'
		args: {'fetch'.
				(root / 'origin') fullName.
				'refs/heads/main:refs/heads/main'}.
	originTip := manager commitFor: 'refs/heads/main' in: root / 'integration.git'.
	result := manager pullOriginFor: 'owner/repo' in: created workspace directory.
	self assert: result isSuccess.
	self assert: (manager commitFor: 'HEAD' in: checkout) equals: originTip.
	self assert: (loaded hasPageNamed: 'Updated integration page').
	self assert: (loaded hasPageNamed: 'Original integration page') not. ]
		ensure: [ registry basicRemoveDB: loaded.
			loaded stopMonitoring. ].
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> pulledOriginUpdatesLoadedMethod [
	<gtExample>
	| created manager root checkout packageName sourcePath repository result fixtureClass |
	created := self integrationFixture.
	manager := self managerForResult: created.
	root := manager cacheDirectory parent.
	checkout := created workspace gitrepsDirectory / 'owner/repo'.
	packageName := 'GtImageIntegrationExample'
			, (UUID new asString copyReplaceAll: '-' with: '').
	self
		commitFile: '.properties'
		contents: '{ #format : #tonel }'
		in: root / 'origin'.
	(root / 'origin' / packageName) ensureCreateDirectory.
	self
		commitFile: packageName , '/package.st'
		contents: 'Package { #name : #' , packageName , ' }'
		in: root / 'origin'.
	sourcePath := packageName , '/' , packageName , '.class.st'.
	self
		advanceIntegrationOriginFor: manager
		file: sourcePath
		contents: (self integrationClassSourceNamed: packageName value: 1).
	self
		assert: (manager pullOriginFor: 'owner/repo' in: created workspace directory) isSuccess.
	repository := IceGitCliRepository on: checkout.
	repository name: 'gt-integration-method-example-' , UUID new asString.
	repository register.
	[ repository workingCopy initializePackagesFromRepository.
	repository workingCopy loadPackageNamed: packageName.
	fixtureClass := Smalltalk globals at: packageName asSymbol.
	self assert: fixtureClass new value equals: 1.
	self assert: repository hasLoadedPackages.
	self
		advanceIntegrationOriginFor: manager
		file: sourcePath
		contents: (self integrationClassSourceNamed: packageName value: 2).
	result := manager pullOriginFor: 'owner/repo' in: created workspace directory.
	self assert: result isSuccess.
	self assert: fixtureClass new value equals: 2.
	self assert: (Smalltalk globals at: packageName asSymbol) == fixtureClass.
	self
		assert: repository workingCopy referenceCommit id
		equals: (manager commitFor: 'HEAD' in: checkout). ]
		ensure: [ repository workingCopy unloadPackageNamed: packageName.
			IceRepository unregisterRepository: repository ifAbsent: [  ].
			(PackageOrganizer default packageNamed: packageName ifAbsent: [ nil. ])
				ifNotNil: [ :package | PackageOrganizer default removePackage: package. ]. ].
	self assert: (Smalltalk globals includesKey: packageName asSymbol) not.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> pushCleanupFailureIsReportedByDirectBackend [
	<gtExample>
	| request manager target marker model error before worktrees |
	request := self contextualPushBatchFixture.
	manager := request manager.
	target := request targets first.
	before := manager
			gitRawAt: target originUrl asFileReference
			args: #('show-ref').
	worktrees := manager
			gitRawAt: target registration checkoutDirectory
			args: #('worktree' 'list' '--porcelain' '-z').
	marker := self lockPushFixtureTemporaryWorktreeFor: target using: manager.
	model := GtGitRepository
			fromIcebergRepository: (IceGitCliRepository on: target registration checkoutDirectory).
	[ [ model
		pushImageBranch: (target registration branch allButFirst: 'refs/heads/' size)
		integrationRef: target integrationRef
		expectedDestination: target expectedDestination. ]
		on: Error
		do: [ :caught | error := caught. ].
	self assert: error notNil.
	self assert: error args first equals: 'worktree'.
	self assert: marker exists.
	self assert: (marker contents trimBoth asFileReference / '.git') isFile.
	self
		assert: (manager gitRawAt: target originUrl asFileReference args: #('show-ref'))
				~= before.
	self
		assert: (manager commitFor: 'refs/heads/main' in: target originUrl asFileReference)
		equals: target registration head. ]
		ensure: [ self
				removeLockedPushFixtureWorktreeAt: marker
				for: target
				using: manager. ].
	self
		assert: (manager
				gitRawAt: target registration checkoutDirectory
				args: #('worktree' 'list' '--porcelain' '-z'))
		equals: worktrees.
	^ error.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> pushCleanupFailurePreservesDirectBackendError [
	<gtExample>
	| request manager target marker model error before worktrees |
	request := self contextualPushBatchFixture.
	manager := request manager.
	target := request targets first.
	before := manager
			gitRawAt: target originUrl asFileReference
			args: #('show-ref').
	worktrees := manager
			gitRawAt: target registration checkoutDirectory
			args: #('worktree' 'list' '--porcelain' '-z').
	manager
		gitRawAt: target originUrl asFileReference
		args: #('config' 'receive.maxInputSize' '1').
	marker := self lockPushFixtureTemporaryWorktreeFor: target using: manager.
	model := GtGitRepository
			fromIcebergRepository: (IceGitCliRepository on: target registration checkoutDirectory).
	[ [ model
		pushImageBranch: (target registration branch allButFirst: 'refs/heads/' size)
		integrationRef: target integrationRef
		expectedDestination: target expectedDestination. ]
		on: Error
		do: [ :caught | error := caught. ].
	self assert: error notNil.
	self assert: error args first equals: 'push'.
	self assert: marker exists.
	self assert: (marker contents trimBoth asFileReference / '.git') isFile.
	self
		assert: (manager gitRawAt: target originUrl asFileReference args: #('show-ref'))
		equals: before. ]
		ensure: [ self
				removeLockedPushFixtureWorktreeAt: marker
				for: target
				using: manager. ].
	self
		assert: (manager
				gitRawAt: target registration checkoutDirectory
				args: #('worktree' 'list' '--porcelain' '-z'))
		equals: worktrees.
	^ error.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> pushOriginConflictCleansTemporaryWorktree [
	<gtExample>
	| created manager checkout before refs worktrees result |
	created := self integrationFixture.
	manager := self managerForResult: created.
	checkout := created workspace gitrepsDirectory / 'owner/repo'.
	self
		commitFile: 'sample.txt'
		contents: 'image conflict'
		in: checkout.
	self
		advanceIntegrationOriginFor: manager
		file: 'sample.txt'
		contents: 'origin conflict'.
	before := self integrationCheckoutSnapshotFor: created.
	refs := manager
			gitRawAt: manager cacheDirectory parent / 'integration.git'
			args: #('show-ref').
	worktrees := manager
			gitRawAt: checkout
			args: #('worktree' 'list' '--porcelain' '-z').
	result := manager pushOriginFor: 'owner/repo' in: created workspace directory.
	self assert: result isSuccess not.
	self assert: (result failed first at: #value) args first equals: 'merge'.
	self assert: (self integrationCheckoutSnapshotFor: created) equals: before.
	self
		assert: (manager
				gitRawAt: manager cacheDirectory parent / 'integration.git'
				args: #('show-ref'))
		equals: refs.
	self
		assert: (manager gitRawAt: checkout args: #('worktree' 'list' '--porcelain' '-z'))
		equals: worktrees.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> pushOriginRejectionPreservesDirtyCheckout [
	<gtExample>
	| created manager checkout origin before refs worktrees result |
	created := self integrationFixture.
	manager := self managerForResult: created.
	checkout := created workspace gitrepsDirectory / 'owner/repo'.
	origin := manager cacheDirectory parent / 'integration.git'.
	self
		commitFile: 'image.txt'
		contents: 'committed image'
		in: checkout.
	self
		advanceIntegrationOriginFor: manager
		file: 'origin.txt'
		contents: 'committed upstream'.
	checkout / 'sample.txt'
		writeStreamDo: [ :stream | 
			stream
				truncate;
				nextPutAll: 'staged'. ].
	manager gitRawAt: checkout args: #('add' '--' 'sample.txt').
	checkout / 'sample.txt'
		writeStreamDo: [ :stream | 
			stream
				truncate;
				nextPutAll: 'unstaged'. ].
	checkout / 'untracked.txt'
		writeStreamDo: [ :stream | stream nextPutAll: 'keep'. ].
	manager gitRawAt: origin args: #('config' 'receive.maxInputSize' '1').
	before := self integrationCheckoutSnapshotFor: created.
	refs := manager gitRawAt: origin args: #('show-ref').
	worktrees := manager
			gitRawAt: checkout
			args: #('worktree' 'list' '--porcelain' '-z').
	result := manager pushOriginFor: 'owner/repo' in: created workspace directory.
	self assert: result isSuccess not.
	self assert: (result failed first at: #value) args first equals: 'push'.
	self assert: (self integrationCheckoutSnapshotFor: created) equals: before.
	self assert: (checkout / 'sample.txt') contents equals: 'unstaged'.
	self assert: (checkout / 'untracked.txt') contents equals: 'keep'.
	self assert: (manager gitRawAt: origin args: #('show-ref')) equals: refs.
	self
		assert: (manager gitRawAt: checkout args: #('worktree' 'list' '--porcelain' '-z'))
		equals: worktrees.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> pushedOriginPreservesCheckout [
	<gtExample>
	| created manager checkout imageTip upstream before result origin merged worktrees |
	created := self integrationFixture.
	manager := self managerForResult: created.
	checkout := created workspace gitrepsDirectory / 'owner/repo'.
	self
		commitFile: 'image.txt'
		contents: 'committed image'
		in: checkout.
	imageTip := manager commitFor: 'HEAD' in: checkout.
	upstream := self
			advanceIntegrationOriginFor: manager
			file: 'origin.txt'
			contents: 'committed upstream'.
	checkout / 'sample.txt'
		writeStreamDo: [ :stream | 
			stream
				truncate;
				nextPutAll: 'staged'. ].
	manager gitRawAt: checkout args: #('add' '--' 'sample.txt').
	checkout / 'sample.txt'
		writeStreamDo: [ :stream | 
			stream
				truncate;
				nextPutAll: 'unstaged'. ].
	checkout / 'untracked.txt'
		writeStreamDo: [ :stream | stream nextPutAll: 'keep'. ].
	before := self integrationCheckoutSnapshotFor: created.
	worktrees := manager
			gitRawAt: checkout
			args: #('worktree' 'list' '--porcelain' '-z').
	result := manager pushOriginFor: 'owner/repo' in: created workspace directory.
	self assert: result isSuccess.
	origin := manager cacheDirectory parent / 'integration.git'.
	merged := (manager
			gitTextAt: origin
			args: #('rev-list' '--parents' '-n' '1' 'refs/heads/main')) substrings
			allButFirst.
	self
		assert: merged
		equals: {upstream.
				imageTip}.
	self assert: (self integrationCheckoutSnapshotFor: created) equals: before.
	self assert: (checkout / 'sample.txt') contents equals: 'unstaged'.
	self assert: (checkout / 'untracked.txt') contents equals: 'keep'.
	self
		assert: (manager gitRawAt: checkout args: #('worktree' 'list' '--porcelain' '-z'))
		equals: worktrees.
	self
		assert: (manager
				gitTextAt: origin
				args: #('for-each-ref' '--format=%(refname)' 'refs/heads/gt-images/'))
				isEmpty.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> recreatedExistingImage [
	<gtExample>
	| created manager image checkout commit result |
	created := self createdAttached.
	manager := self managerForResult: created.
	image := created workspace directory.
	checkout := image / 'gitreps' / 'owner' / 'repo'.
	GtGitImageWorktreeExamples new
		commit: 'Keep committed change'
		in: (IceGitCliRepository on: checkout).
	commit := manager commitFor: 'HEAD' in: checkout.
	result := manager recreate: 'owner/repo' in: image.
	self assert: result isSuccess.
	self assert: (manager commitFor: 'HEAD' in: checkout) equals: commit.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> recreatedFallbackAfterBranchDeletion [
	<gtExample>
	| created manager image checkout origin commit result |
	created := self createdAttached.
	manager := self managerForResult: created.
	image := created workspace directory.
	checkout := image / 'gitreps' / 'owner' / 'repo'.
	self
		assert: (manager
				removeFrom: image
				repositories: nil
				force: false
				deleteBranches: true) isSuccess.
	origin := IceGitCliRepository on: manager cacheDirectory parent / 'origin'.
	GtGitImageWorktreeExamples new commit: 'New manifest branch tip' in: origin.
	commit := manager commitFor: 'HEAD' in: origin location.
	result := manager recreate: 'owner/repo' in: image.
	self assert: result isSuccess.
	self assert: (manager commitFor: 'HEAD' in: checkout) equals: commit.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> recreatedManifestFallback [
	<gtExample>
	| manager image result |
	manager := self lifecycleFixture.
	image := (manager cacheDirectory parent / 'image') ensureCreateDirectory.
	result := manager recreate: 'owner/repo' in: image.
	self assert: result isSuccess.
	self
		assert: result workspace worktrees first branch
		equals: 'refs/heads/gt-images/image'.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> recreatedRetainedImageTip [
	<gtExample>
	| created manager image checkout repository commit result |
	created := self createdAttached.
	manager := self managerForResult: created.
	image := created workspace directory.
	checkout := image / 'gitreps' / 'owner' / 'repo'.
	GtGitImageWorktreeExamples new
		commit: 'Retained image history'
		in: (IceGitCliRepository on: checkout).
	repository := manager cacheDirectory / 'owner' / 'repo'.
	commit := manager commitFor: 'HEAD' in: checkout.
	self assert: (manager removeFrom: image) isSuccess.
	manager
		gitRawAt: repository
		args: #('remote' 'set-url' 'origin' '/missing-fixture-origin').
	self
		writeManifestFor: manager
		rows: {{'owner/repo'.
					'/missing-fixture-origin'.
					'refs/tags/v1'}}.
	result := manager recreate: 'owner/repo' in: image.
	self assert: result isSuccess.
	self assert: (manager commitFor: 'HEAD' in: checkout) equals: commit.
	self
		assert: result workspace worktrees first branch
		equals: 'refs/heads/gt-images/image'.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> recreatedStaleRegistration [
	<gtExample>
	| created manager image checkout result |
	created := self createdAttached.
	manager := self managerForResult: created.
	image := created workspace directory.
	checkout := image / 'gitreps' / 'owner' / 'repo'.
	checkout moveTo: manager cacheDirectory parent / 'displaced'.
	result := manager recreate: 'owner/repo' in: image.
	self assert: result isSuccess.
	self assert: result workspace worktrees size equals: 1.
	self assert: result workspace worktrees first exists.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> recreatedTagWithIdenticalAlias [
	<gtExample>
	| created manager image checkout result |
	created := self createdBootstrap.
	manager := self managerForResult: created.
	image := created workspace directory.
	checkout := image / 'gitreps' / 'owner' / 'repo'.
	self
		writeManifestFor: manager
		rows: {{'owner/repo'.
					(manager cacheDirectory parent / 'origin') fullName.
					'refs/tags/v1'.
					'v1'}}.
	result := manager recreate: 'owner/repo' in: image.
	self assert: result isSuccess.
	self
		assert: (manager gitTextAt: checkout args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/gt-images/image'.
	self
		assert: (manager
				commitFor: 'refs/heads/v1'
				in: manager cacheDirectory / 'owner' / 'repo')
		equals: (manager
				commitFor: 'refs/tags/v1'
				in: manager cacheDirectory / 'owner' / 'repo').
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> recreationPreflightsOnlySelectedCache [
	<gtExample>
	| created manager result secondOrigin |
	created := self attachedTwoRepositoryFixture.
	manager := self managerForResult: created.
	secondOrigin := (manager cacheDirectory parent / 'unexpected-origin') fullName.
	manager
		gitRawAt: manager cacheDirectory / 'owner' / 'two'
		args: {'remote'.
				'set-url'.
				'origin'.
				secondOrigin}.
	result := manager recreate: 'owner/one' in: created workspace directory.
	self assert: result isSuccess.
	self assert: result workspace worktrees size equals: 2.
	self
		assert: (manager
				gitTextAt: manager cacheDirectory / 'owner' / 'two'
				args: #('remote' 'get-url' 'origin'))
		equals: secondOrigin.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> recreationRejectsExistingRefNamespaceConflicts [
	<gtExample>
	^ {self
			namespaceConflictWithExisting: 'refs/heads/blocked/child'
			buildRef: 'refs/remotes/origin/main'
			alias: 'blocked'.
		self
			namespaceConflictWithExisting: 'refs/heads/blocked'
			buildRef: 'refs/remotes/origin/main'
			alias: 'blocked/child'.
		self
			namespaceConflictWithExisting: 'refs/heads/v1/child'
			buildRef: 'refs/tags/v1'
			alias: 'master'.
		self
			namespaceConflictWithExisting: 'refs/heads/gt-images/image/child'
			buildRef: 'refs/remotes/origin/main'
			alias: 'master'.
		self
			namespaceConflictWithExisting: 'refs/heads/gt-images'
			buildRef: 'refs/remotes/origin/main'
			alias: 'master'}.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> recreationRejectsPlannedRefNamespaceConflicts [
	<gtExample>
	^ {self
			namespaceConflictWithExisting: ''
			buildRef: 'refs/tags/v1'
			alias: 'v1/child'.
		self
			namespaceConflictWithExisting: ''
			buildRef: 'refs/tags/v1'
			alias: 'gt-images'}.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> recreationReportsUnrelatedRefreshFailure [
	<gtExample>
	| created manager origin directory result |
	created := self createdAttached.
	manager := self managerForResult: created.
	origin := manager cacheDirectory parent / 'origin'.
	directory := manager cacheDirectory / 'owner' / 'unrelated'.
	manager
		gitRawAt: origin
		args: {'clone'.
				origin fullName.
				directory fullName}.
	self
		writeManifestFor: manager
		rows: {{'owner/repo'.
					origin fullName.
					'refs/remotes/origin/main'}.
				{'owner/unrelated'.
					origin fullName.
					'refs/remotes/origin/main'}}.
	result := manager recreate: 'owner/repo' in: created workspace directory.
	self assert: result isPartial.
	self
		assert: (result completed anySatisfy: [ :each | (each at: #phase) = #recreate. ]).
	self assert: result failed size equals: 1.
	self assert: (result failed first at: #phase) equals: #refresh.
	self
		assert: (created workspace directory / 'gitreps' / 'owner' / 'repo') isDirectory.
	^ result.
]

{ #category : #private }
GtGitImageWorktreesExamples >> registrationValues: aCollection [
	^ aCollection
		collect: [ :each | 
			{each repositoryPath.
				each centralDirectory.
				each checkoutDirectory.
				each head.
				each branch.
				each attributes}. ].
]

{ #category : #examples }
GtGitImageWorktreesExamples >> rejectedRelocatedRecreateMissing: missing [
	| fixture created request manager registration canonical checkout before selectedBefore worktrees lock outcome underLockError action host spawned form scripter button |
	fixture := self contextualRecreateRelocatedFixture.
	created := fixture first.
	request := fixture second.
	manager := request manager.
	checkout := request checkoutPath asFileReference.
	canonical := created workspace gitrepsDirectory / request repositoryPath.
	missing
		ifTrue: [ checkout fullName asFileReference
				moveTo: manager cacheDirectory parent / 'missing-relocated-checkout'. ].
	registration := manager registrations
			detect: [ :each | each checkoutDirectory = checkout. ].
	self assert: registration exists equals: missing not.
	self
		assert: (registration operationUnavailableReasonFor: #recreate)
		equals: request unavailableReason.
	self assert: (registration contextualMenuActionsFor: #(recreate)) isEmpty.
	before := self integrationCheckoutSnapshotFor: created.
	selectedBefore := missing
			ifFalse: [ manager gitRawAt: checkout args: #('status' '--porcelain' '-z'). ].
	worktrees := manager
			gitRawAt: canonical
			args: #('worktree' 'list' '--porcelain' '-z').
	lock := manager cacheDirectory / '.build.lock'.
	lock exists ifTrue: [ lock delete. ].
	request force: true.
	outcome := request execute.
	self assert: outcome isSuccess not.
	self assert: outcome completed isEmpty.
	self
		assert: ((outcome failed first at: #value) messageText
				includesSubstring: 'relocated checkout').
	self assert: lock exists not.
	manager
		withCacheLockDo: [ [ request validateTargetWith: manager. ]
				on: Error
				do: [ :error | underLockError := error. ]. ].
	self assert: underLockError notNil.
	self
		assert: (underLockError messageText includesSubstring: 'relocated checkout').
	self assert: (self integrationCheckoutSnapshotFor: created) equals: before.
	self
		assert: (canonical / 'canonical-dirty.txt') contents
		equals: 'must survive force'.
	self
		assert: (manager gitRawAt: canonical args: #('worktree' 'list' '--porcelain' '-z'))
		equals: worktrees.
	missing
		ifFalse: [ self
				assert: (manager gitRawAt: checkout args: #('status' '--porcelain' '-z'))
				equals: selectedBefore.
			self
				assert: (checkout / 'selected-dirty.txt') contents
				equals: 'selected checkout stays'. ].
	host := BrButton new.
	spawned := OrderedCollection new.
	host when: GtPhlowObjectToSpawn do: [ :event | spawned add: event. ].
	action := registration gtActionRecreateFor: GtPhlowAction new.
	self assert: action label equals: 'Recreate unavailable'.
	action performActionOn: host.
	self assert: spawned size equals: 1.
	self assert: spawned first tool object equals: request unavailableReason.
	self assert: request promise isNil.
	form := (request gtMagritteFor: GtPhlowView empty) asElement.
	self
		assert: (form
				allChildrenBreadthFirstSelect: [ :each | each isKindOf: GtMagritteActionElement. ])
				isEmpty.
	button := action asElement: [ :each | each. ] withHostElement: host.
	scripter := BlScripter new.
	scripter
		model: request;
		element: (BrVerticalPane new
				matchParent;
				addChild: button;
				addChild: form;
				yourself).
	scripter pulseUntilReady.
	^ {request.
		scripter.
		outcome.
		underLockError}.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> releaseAggregatesFailures [
	<gtExample>
	| manager image bootstrap checkout headPath lock result |
	manager := self twoRepositoryFixture.
	image := manager cacheDirectory parent / 'image'.
	bootstrap := manager createIn: image bootstrap: true.
	self assert: bootstrap isSuccess.
	checkout := image / 'gitreps' / 'owner' / 'one'.
	headPath := (manager
			gitTextAt: checkout
			args: #('rev-parse' '--path-format=absolute' '--git-path' 'HEAD'))
			asFileReference.
	lock := headPath parent / 'HEAD.lock'.
	lock writeStreamDo: [ :stream | stream nextPutAll: 'fixture lock'. ].
	[ result := manager releaseBootstrapIn: image.
	self assert: result isPartial.
	self assert: result failed size equals: 1.
	self assert: result completed size equals: 1.
	self
		assert: (manager
				gitSucceedsAt: image / 'gitreps' / 'owner' / 'two'
				args: #('symbolic-ref' '--quiet' 'HEAD')) not. ]
		ensure: [ lock exists ifTrue: [ lock delete. ]. ].
	^ result.
]

{ #category : #'examples - contextual release' }
GtGitImageWorktreesExamples >> releasePreservationSnapshotAt: checkout with: manager [
	| index |
	index := (manager gitTextAt: checkout args: #('rev-parse' '--git-path' 'index'))
			asFileReference.
	^ {manager commitFor: 'HEAD' in: checkout.
		index binaryReadStreamDo: #contents.
		manager gitRawAt: checkout args: #('status' '--porcelain=v1' '-z').
		(checkout / 'sample.txt') contents.
		(checkout / 'untracked.txt') contents.
		manager
			gitTextAt: checkout
			args: #('for-each-ref' '--format=%(refname) %(objectname)').
		manager gitTextAt: checkout args: #('config' '--local' '--list')}.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> releasedBootstrap [
	<gtExample>
	| bootstrap workspace manager result checkout before commit |
	bootstrap := self createdBootstrap.
	workspace := bootstrap workspace.
	manager := GtGitImageWorktrees new
			cacheDirectory: workspace directory parent / 'cache';
			defaultManifest: workspace directory parent / 'manifest.tsv';
			yourself.
	checkout := workspace gitrepsDirectory / 'owner' / 'repo'.
	checkout / 'sample.txt'
		writeStreamDo: [ :stream | 
			stream
				nextPutAll: 'dirty';
				lf. ].
	manager gitRawAt: checkout args: #('add' '--' 'sample.txt').
	before := manager gitRawAt: checkout args: #('status' '--porcelain' '-z').
	commit := manager commitFor: 'HEAD' in: checkout.
	result := manager releaseBootstrapIn: workspace directory.
	self assert: result isSuccess.
	self
		assert: (manager gitRawAt: checkout args: #('status' '--porcelain' '-z'))
		equals: before.
	self assert: (manager commitFor: 'HEAD' in: checkout) equals: commit.
	self
		assert: (manager gitSucceedsAt: checkout args: #('symbolic-ref' '--quiet' 'HEAD')) not.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> removeLockedPushFixtureWorktreeAt: marker for: target using: manager [
	| location |
	marker exists ifFalse: [ ^ self. ].
	location := marker contents trimBoth asFileReference.
	self assert: (location basename beginsWith: 'gt-git-push-').
	self assert: (location / '.git') isFile.
	manager
		gitRawAt: target registration centralDirectory
		args: {'worktree'.
				'unlock'.
				location fullName}.
	manager
		gitRawAt: target registration centralDirectory
		args: {'worktree'.
				'remove'.
				'--force'.
				location fullName}.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> removedBranchWithMissingImage [
	<gtExample>
	| created manager image result |
	created := self createdAttached.
	manager := self managerForResult: created.
	image := created workspace directory fullName asFileReference.
	created workspace directory
		moveTo: manager cacheDirectory parent / 'moved-image'.
	result := manager removeBranch: 'gt-images/image'.
	self assert: result isSuccess.
	self assert: result workspaces size equals: 1.
	self assert: result workspaces first directory equals: image.
	self assert: result workspaces first exists not.
	self assert: result workspaces first worktrees isEmpty.
	self assert: manager registrations isEmpty.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> removedBranchWithoutCheckout [
	<gtExample>
	| created manager image repository result |
	created := self createdAttached.
	manager := self managerForResult: created.
	image := created workspace directory.
	repository := manager cacheDirectory / 'owner' / 'repo'.
	self assert: (manager removeFrom: image) isSuccess.
	result := manager
			removeBranch: 'gt-images/image'
			repositories: #('owner/repo')
			force: false
			deleteBranches: true.
	self assert: result isSuccess.
	self
		assert: (manager commitFor: 'refs/heads/gt-images/image' in: repository) isNil.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> removedImageDeletesBranch [
	<gtExample>
	| created manager result |
	created := self createdAttached.
	manager := self managerForResult: created.
	result := manager
			removeFrom: created workspace directory
			repositories: nil
			force: false
			deleteBranches: true.
	self assert: result isSuccess.
	self
		assert: (manager
				commitFor: 'refs/heads/gt-images/image'
				in: manager cacheDirectory / 'owner' / 'repo') isNil.
	self assert: manager registrations isEmpty.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> removedImageKeepsHistory [
	<gtExample>
	| created manager image repository commit result |
	created := self createdAttached.
	manager := self managerForResult: created.
	image := created workspace directory.
	repository := manager cacheDirectory / 'owner' / 'repo'.
	commit := manager commitFor: 'refs/heads/gt-images/image' in: repository.
	result := manager removeFrom: image.
	self assert: result isSuccess.
	self assert: (image / 'gitreps') exists not.
	self assert: image isDirectory.
	self
		assert: (manager commitFor: 'refs/heads/gt-images/image' in: repository)
		equals: commit.
	self assert: result workspace worktrees isEmpty.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> removedOrdinaryBootstrapBranch [
	<gtExample>
	| created manager result repository |
	created := self createdBootstrap.
	manager := self managerForResult: created.
	repository := manager cacheDirectory / 'owner' / 'repo'.
	result := manager
			removeBranch: 'main'
			repositories: #('owner/repo')
			force: false
			deleteBranches: false.
	self assert: result isSuccess.
	self assert: (manager commitFor: 'refs/heads/main' in: repository) notNil.
	self assert: manager registrations isEmpty.
	self assert: repository isDirectory.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> resultWorkspaceAfterPartialFailure [
	<gtExample>
	| result worktrees |
	result := self releaseAggregatesFailures.
	worktrees := result workspace worktrees.
	self assert: result isPartial.
	self assert: result failed size equals: 1.
	self assert: worktrees size equals: 2.
	self
		assert: (worktrees detect: [ :each | each repositoryPath = 'owner/one'. ]) branch
		equals: 'refs/heads/main'.
	self
		assert: (worktrees detect: [ :each | each repositoryPath = 'owner/two'. ]) branch isNil.
	self
		assert: (self
				registrationValues: (result workspace gtWorktreesFor: GtPhlowView empty) itemsProviderComputation
						value)
		equals: (self registrationValues: worktrees).
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> resultWorkspaceAfterSuccess [
	<gtExample>
	| result worktrees |
	result := self createdAttached.
	worktrees := result workspace worktrees.
	self assert: worktrees size equals: 1.
	self assert: worktrees first repositoryPath equals: 'owner/repo'.
	self assert: worktrees first branch equals: 'refs/heads/gt-images/image'.
	self assert: worktrees first exists.
	self
		assert: (self
				registrationValues: (result workspace gtWorktreesFor: GtPhlowView empty) itemsProviderComputation
						value)
		equals: (self registrationValues: worktrees).
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> runGenerationFromRenderedForm [
	<gtExample>
	| fixture manager request scripter acceptId updates spawned |
	fixture := self manifestGenerationFixture.
	manager := fixture at: #manager.
	request := manager operationRequestFor: #generate.
	request
		sourcePath: (fixture at: #source) fullName;
		outputPath: (fixture at: #output) fullName.
	updates := 0.
	spawned := nil.
	scripter := BlScripter new
			maxPulseElapsedTime: 5 seconds;
			yourself.
	scripter model: request.
	scripter element: request asGtMagritteViewModel asElement.
	scripter element
		when: GtPhlowToolUpdateWish
		do: [ :event | updates := updates + 1. ].
	scripter element when: GtPhlowObjectToSpawn do: [ :event | spawned := event. ].
	acceptId := GtMagritteActionElementId new
			description: request magritteAcceptAction.
	scripter clickStep: [ :step | step // acceptId. ].
	self waitUntil: [ request promise notNil. ].
	request promise wait.
	scripter pulseUntilReady.
	self assert: request result isSuccess.
	self assert: manager operationResults first == request result.
	self assert: (fixture at: #output) isFile.
	self assert: updates equals: 1.
	self assert: spawned notNil.
	^ scripter.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> sameManagerDifferentProcessesSerialize [
	<gtExample>
	| manager entered done worker |
	manager := self lifecycleFixture.
	entered := false.
	done := Semaphore new.
	[ manager
		withCacheLockDo: [ worker := [ manager withCacheLockDo: [ entered := true. ].
				done signal. ] fork.
			(Delay forMilliseconds: 75) wait.
			self assert: entered not. ].
	self assert: (done waitTimeoutMilliseconds: 5000) not.
	self assert: entered. ]
		ensure: [ worker ifNotNil: [ worker isTerminated ifFalse: [ worker terminate. ]. ]. ].
	^ manager.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> selectedBranchRemoval [
	<gtExample>
	| created manager image result |
	created := self attachedTwoRepositoryFixture.
	manager := self managerForResult: created.
	image := created workspace directory.
	result := manager
			removeBranch: 'gt-images/image'
			repositories: #('owner/one' 'owner/one')
			force: false
			deleteBranches: true.
	self assert: result isSuccess.
	self assert: (image / 'gitreps' / 'owner' / 'one') exists not.
	self assert: (image / 'gitreps' / 'owner' / 'two') isDirectory.
	self
		assert: (manager
				commitFor: 'refs/heads/gt-images/image'
				in: manager cacheDirectory / 'owner' / 'one') isNil.
	self
		assert: (manager
				commitFor: 'refs/heads/gt-images/image'
				in: manager cacheDirectory / 'owner' / 'two') notNil.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> selectedImageRemoval [
	<gtExample>
	| created manager image result |
	created := self attachedTwoRepositoryFixture.
	manager := self managerForResult: created.
	image := created workspace directory.
	result := manager removeFrom: image repositories: #('owner/one').
	self assert: result isSuccess.
	self assert: (image / 'gitreps' / 'owner' / 'one') exists not.
	self assert: (image / 'gitreps' / 'owner' / 'two') isDirectory.
	self assert: result workspace worktrees size equals: 1.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> staleRegistrationReused [
	<gtExample>
	| bootstrap manager checkout result |
	bootstrap := self createdBootstrap.
	manager := self managerForResult: bootstrap.
	checkout := bootstrap workspace gitrepsDirectory / 'owner' / 'repo'.
	checkout moveTo: manager cacheDirectory parent / 'displaced'.
	result := manager createIn: bootstrap workspace directory bootstrap: true.
	self assert: result isSuccess.
	self assert: (manager registrations count: #exists) equals: 1.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> strictEndOfLineRemovalAndRecreation [
	<gtExample>
	| created manager image checkout bytes result |
	created := self createdAttached.
	manager := self managerForResult: created.
	image := created workspace directory.
	checkout := image / 'gitreps' / 'owner' / 'repo'.
	bytes := ('first' , String crlf) utf8Encoded.
	checkout / 'sample.txt'
		binaryWriteStreamDo: [ :stream | stream nextPutAll: bytes. ].
	result := manager removeFrom: image.
	self assert: result isSuccess not.
	self assert: checkout isDirectory.
	result := manager recreate: 'owner/repo' in: image.
	self assert: result isSuccess not.
	self
		assert: (checkout / 'sample.txt' binaryReadStreamDo: [ :stream | stream upToEnd. ])
		equals: bytes.
	result := manager
			recreate: 'owner/repo'
			in: image
			force: true.
	self assert: result isSuccess.
	self assert: (checkout / 'sample.txt') contents equals: 'first' , String lf.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> symlinkedCentralRepository [
	<gtExample>
	| manager directory alias registrations |
	manager := self discovery.
	directory := manager cacheDirectory / 'owner' / 'repo'.
	alias := directory parent / 'alias'.
	self link: directory fullName to: alias.
	registrations := manager registrations.
	self assert: registrations size equals: 4.
	self assert: manager registeredWorktrees size equals: 2.
	self
		assert: (registrations allSatisfy: [ :each | each centralDirectory = directory. ]).
	self
		assert: (registrations noneSatisfy: [ :each | each checkoutDirectory = directory. ]).
	self assert: (manager registeredWorktreesMatching: '') size equals: 2.
	^ manager.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> tagAndAliasCollisions [
	<gtExample>
	| manager origin result image |
	manager := self lifecycleFixture.
	origin := manager cacheDirectory parent / 'origin'.
	manager gitRawAt: origin args: #('branch' 'v1').
	self
		writeManifestFor: manager
		rows: {{'owner/repo'.
					origin fullName.
					'refs/tags/v1'}}.
	image := manager cacheDirectory parent / 'image'.
	result := manager createIn: image bootstrap: true.
	self assert: result isSuccess not.
	self assert: (image / 'gitreps' / 'owner' / 'repo') exists not.
	self
		writeManifestFor: manager
		rows: {{'owner/repo'.
					origin fullName.
					'refs/remotes/origin/main'.
					'v1'}}.
	result := manager createIn: image bootstrap: true.
	self assert: result isSuccess not.
	self assert: (image / 'gitreps' / 'owner' / 'repo') exists not.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> tagPinnedBootstrap [
	<gtExample>
	| manager image result checkout |
	manager := self lifecycleFixture.
	self
		writeManifestFor: manager
		rows: {{'owner/repo'.
					(manager cacheDirectory parent / 'origin') fullName.
					'refs/tags/v1'.
					'master'}}.
	image := manager cacheDirectory parent / 'image'.
	result := manager createIn: image bootstrap: true.
	self assert: result isSuccess.
	checkout := image / 'gitreps' / 'owner' / 'repo'.
	self
		assert: (manager gitTextAt: checkout args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/v1'.
	manager
		gitRawAt: checkout
		args: #('config' 'branch.gt-images/image.gtIntegrationRef' 'refs/remotes/origin/old').
	result := manager attachIn: image.
	self assert: result isSuccess.
	self
		assert: (manager
				gitSucceedsAt: checkout
				args: #('config' '--get' 'branch.gt-images/image.gtIntegrationRef')) not.
	^ result.
]

{ #category : #'examples - contextual pull' }
GtGitImageWorktreesExamples >> tagPinnedContextualPullFromDefault [
	<gtExample>
	| request manager upstream outcome |
	request := self tagPinnedPullFixtureForDefault: 'main'.
	manager := request manager.
	self assert: request isReady.
	upstream := self
			advanceIntegrationOriginFor: manager
			file: 'tag-default.txt'
			contents: 'pulled origin default'.
	outcome := request execute.
	self assert: outcome isSuccess.
	self
		assert: outcome outcomes first first integrationRef
		equals: 'refs/remotes/origin/main'.
	self
		assert: outcome outcomes first first originUrl
		equals: (manager cacheDirectory parent / 'integration.git') fullName.
	self
		assert: (manager
				commitFor: 'HEAD'
				in: request targets first registration checkoutDirectory)
		equals: upstream.
	self
		assert: (request targets first registration checkoutDirectory / 'tag-default.txt')
				contents
		equals: 'pulled origin default'.
	self assert: manager manifestEntries first buildRef equals: 'refs/tags/v1'.
	^ outcome.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> tagPinnedOriginRequiresExplicitBranch [
	<gtExample>
	| created manager checkout result before |
	created := self integrationFixtureForRef: 'refs/tags/v1'.
	manager := self managerForResult: created.
	checkout := created workspace gitrepsDirectory / 'owner/repo'.
	manager
		gitSucceedsAt: checkout
		args: #('symbolic-ref' '--delete' 'refs/remotes/origin/HEAD').
	before := self integrationCheckoutSnapshotFor: created.
	{#pushOriginFor:in:}
		do: [ :selector | 
			result := manager
					perform: selector
					with: 'owner/repo'
					with: created workspace directory.
			self assert: result isSuccess not.
			self
				assert: ((result failed first at: #value) messageText
						includesSubstring: 'Origin default branch').
			self assert: (self integrationCheckoutSnapshotFor: created) equals: before. ].
	manager
		gitRawAt: checkout
		args: #('config' 'branch.gt-images/image.remote' 'origin').
	manager
		gitRawAt: checkout
		args: #('config' 'branch.gt-images/image.merge' 'refs/heads/main').
	self
		advanceIntegrationOriginFor: manager
		file: 'origin.txt'
		contents: 'explicit tag integration'.
	result := manager pullOriginFor: 'owner/repo' in: created workspace directory.
	self assert: result isSuccess.
	self
		assert: (checkout / 'origin.txt') contents
		equals: 'explicit tag integration'.
	^ result.
]

{ #category : #fixtures }
GtGitImageWorktreesExamples >> tagPinnedPullFixtureForDefault: aBranch [
	| created manager central origin tip |
	created := self integrationFixtureForRef: 'refs/tags/v1'.
	manager := self managerForResult: created.
	central := manager cacheDirectory / 'owner/repo'.
	origin := manager cacheDirectory parent / 'integration.git'.
	tip := manager commitFor: 'refs/heads/main' in: origin.
	manager
		gitRawAt: origin
		args: {'update-ref'.
				'refs/heads/' , aBranch.
				tip}.
	manager
		gitRawAt: origin
		args: {'symbolic-ref'.
				'HEAD'.
				'refs/heads/' , aBranch}.
	manager
		gitRawAt: central
		args: {'update-ref'.
				'refs/remotes/origin/' , aBranch.
				tip}.
	manager
		gitRawAt: central
		args: {'symbolic-ref'.
				'refs/remotes/origin/HEAD'.
				'refs/remotes/origin/' , aBranch}.
	^ manager registrations first operationRequestFor: #pullOrigin.
]

{ #category : #'examples - contextual pull' }
GtGitImageWorktreesExamples >> tagPinnedPullRejectsUnavailableDefaults [
	<gtExample>
	| request manager checkout reasons |
	request := self tagPinnedPullFixtureForDefault: 'main'.
	manager := request manager.
	checkout := request targets first registration checkoutDirectory.
	reasons := OrderedCollection new.
	manager
		gitRawAt: checkout
		args: #('symbolic-ref' '--delete' 'refs/remotes/origin/HEAD').
	request targets: nil.
	self assert: request isReady not.
	reasons add: request targets first unavailableReason.
	self
		assert: reasons last
		equals: 'Origin default branch is unavailable: refs/remotes/origin/HEAD must be symbolic.'.
	#('refs/heads/main' 'refs/remotes/upstream/main' 'refs/remotes/origin/gt-images/wrong')
		do: [ :ref | 
			manager
				gitRawAt: checkout
				args: {'symbolic-ref'.
						'refs/remotes/origin/HEAD'.
						ref}.
			request targets: nil.
			self assert: request isReady not.
			reasons add: request targets first unavailableReason.
			self
				assert: reasons last
				equals: 'Origin default branch must resolve to one non-image branch on origin.'. ].
	manager
		gitRawAt: checkout
		args: #('symbolic-ref' 'refs/remotes/origin/HEAD' 'refs/remotes/origin/missing-default').
	request targets: nil.
	self assert: request isReady not.
	reasons add: request targets first unavailableReason.
	self
		assert: reasons last
		equals: 'Origin default branch target is unavailable locally: refs/remotes/origin/missing-default'.
	^ reasons.
]

{ #category : #'examples - contextual pull' }
GtGitImageWorktreesExamples >> tagPinnedPullUsesRecordedDefaultBranches [
	<gtExample>
	^ #('main' 'master' 'release/upstream')
		collect: [ :branch | 
			| request |
			request := self tagPinnedPullFixtureForDefault: branch.
			self assert: request isReady.
			self
				assert: request targets first integrationRef
				equals: 'refs/remotes/origin/' , branch.
			self
				assert: request manager manifestEntries first buildRef
				equals: 'refs/tags/v1'.
			request. ].
]

{ #category : #examples }
GtGitImageWorktreesExamples >> tagWithIdenticalBootstrapAlias [
	<gtExample>
	| manager image result checkout |
	manager := self lifecycleFixture.
	self
		writeManifestFor: manager
		rows: {{'owner/repo'.
					(manager cacheDirectory parent / 'origin') fullName.
					'refs/tags/v1'.
					'v1'}}.
	image := manager cacheDirectory parent / 'image'.
	result := manager createIn: image bootstrap: true.
	self assert: result isSuccess.
	checkout := image / 'gitreps' / 'owner' / 'repo'.
	self
		assert: (manager gitTextAt: checkout args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/v1'.
	self
		assert: (manager
				commitFor: 'refs/heads/v1'
				in: manager cacheDirectory / 'owner' / 'repo')
		equals: (manager
				commitFor: 'refs/tags/v1'
				in: manager cacheDirectory / 'owner' / 'repo').
	result := manager createIn: image bootstrap: true.
	self assert: result isSuccess.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> twoRepositoryFixture [
	<gtExample>
	| manager origin |
	manager := self lifecycleFixture.
	origin := (manager cacheDirectory parent / 'origin') fullName.
	self
		writeManifestFor: manager
		rows: {{'owner/one'.
					origin.
					'refs/remotes/origin/main'}.
				{'owner/two'.
					origin.
					'refs/remotes/origin/main'}}.
	^ manager.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> unrelatedBranchIsSkipped [
	<gtExample>
	| bootstrap manager checkout commit result |
	bootstrap := self createdBootstrap.
	manager := self managerForResult: bootstrap.
	checkout := bootstrap workspace gitrepsDirectory / 'owner' / 'repo'.
	commit := manager commitFor: 'HEAD' in: checkout.
	manager
		gitRawAt: checkout
		args: {'update-ref'.
				'refs/heads/local-work'.
				commit}.
	manager
		gitRawAt: checkout
		args: #('symbolic-ref' 'HEAD' 'refs/heads/local-work').
	result := manager releaseBootstrapIn: bootstrap workspace directory.
	self assert: result isSuccess.
	self assert: result skipped size equals: 1.
	self
		assert: (manager gitTextAt: checkout args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/local-work'.
	result := manager attachIn: bootstrap workspace directory.
	self assert: result isSuccess.
	self assert: result skipped size equals: 1.
	self
		assert: (manager gitTextAt: checkout args: #('symbolic-ref' 'HEAD'))
		equals: 'refs/heads/local-work'.
	^ result.
]

{ #category : #examples }
GtGitImageWorktreesExamples >> viewContents [
	<gtExample>
	| manager entry worktree workspace |
	manager := self discovery.
	entry := self manifestEntries first.
	worktree := manager registeredWorktrees first.
	workspace := manager workspaces first.
	self
		assert: (manager gtImagesFor: GtPhlowView empty) itemsProviderComputation value size
		equals: 2.
	self
		assert: (manager gtWorktreesFor: GtPhlowView empty) itemsProviderComputation value size
		equals: 1.
	self
		assert: (manager gtDetachedWorktreesFor: GtPhlowView empty) itemsProviderComputation
				value size
		equals: 1.
	self
		assert: (manager gtManifestFor: GtPhlowView empty) itemsProviderComputation value size
		equals: 1.
	self
		assert: (entry gtBuildFor: GtPhlowView empty) itemsProviderComputation value size
		equals: 4.
	self
		assert: (worktree gtRegistrationFor: GtPhlowView empty) itemsProviderComputation value
				size
		equals: 10.
	self
		assert: (workspace gtWorktreesFor: GtPhlowView empty) itemsProviderComputation value
				size
		equals: 1.
	^ manager.
]

{ #category : #fixtures }
GtGitImageWorktreesExamples >> waitUntil: aBlock [
	| deadline |
	deadline := Time millisecondClockValue + 5000.
	[ aBlock value. ]
		whileFalse: [ Time millisecondClockValue > deadline
				ifTrue: [ self error: 'Timed out waiting for fixture process'. ].
			(Delay forMilliseconds: 10) wait. ].
]

{ #category : #examples }
GtGitImageWorktreesExamples >> workspaceRefreshPreservesFailures [
	<gtExample>
	| manager directory origin result |
	manager := self lifecycleFixture.
	directory := manager cacheDirectory / 'owner' / 'repo'.
	directory parent ensureCreateDirectory.
	origin := manager cacheDirectory parent / 'origin'.
	manager
		gitRawAt: origin
		args: {'clone'.
				origin fullName.
				directory fullName}.
	result := manager createIn: manager cacheDirectory parent / 'image'.
	self assert: result failed size equals: 2.
	self assert: (result failed first at: #phase) equals: #preflight.
	self assert: (result failed second at: #phase) equals: #refresh.
	self
		assert: ((result failed first at: #value) messageText includesSubstring: 'Not a bare').
	^ result.
]

{ #category : #fixtures }
GtGitImageWorktreesExamples >> writeManifestFor: manager rows: rows [
	manager defaultManifest
		writeStreamDo: [ :stream | 
			stream truncate.
			rows
				do: [ :row | 
					stream
						nextPutAll: (String tab join: row);
						lf. ]. ].
]
