"
I configure one explicit image-worktree operation. Opening my form is read-only. Run captures configuration and executes through a native GT notification job, retaining its result and refreshing the owning manager.
"
Class {
	#name : #GtGitImageWorktreeOperation,
	#superclass : #Object,
	#instVars : [
		'manager',
		'operation',
		'cachePath',
		'manifestPath',
		'imagePath',
		'repositoryPath',
		'repositorySelection',
		'branch',
		'sourcePath',
		'outputPath',
		'basePath',
		'bootstrap',
		'force',
		'deleteBranches',
		'result',
		'running',
		'executionLock',
		'promise',
		'sourceContext'
	],
	#category : #'GToolkit4Git-Model'
}

{ #category : #accessing }
GtGitImageWorktreeOperation class >> specifications [
	^ #(#(generate 'Generate manifest' 'Discover checkout refs and atomically write a manifest') #(create 'Create image worktrees' 'Prepare repositories and attach image branches') #(attach 'Attach image branches' 'Attach prepared worktrees without replacing files') #(releaseBootstrap 'Release bootstrap branches' 'Detach bootstrap branches without replacing files') #(recreate 'Recreate one checkout' 'Recreate a checkout at retained image history or its build ref') #(removeImage 'Remove image checkouts' 'Remove selected checkouts from an image') #(removeBranch 'Remove branch worktrees' 'Remove registrations by explicit branch name') #(pullOrigin 'Pull from origin' 'Merge the integration branch into one image checkout') #(pushOrigin 'Push to origin' 'Merge committed image history and push the integration branch')).
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> basePath [
	^ basePath.
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> basePath: aValue [
	basePath := aValue.
]

{ #category : #magritte }
GtGitImageWorktreeOperation >> basePathDescription [
	<magritteDescription>
	^ self
		stringDescription: #basePath
		label: 'Base manifest file (optional)'
		priority: 3.
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> bootstrap [
	^ bootstrap.
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> bootstrap: aValue [
	bootstrap := aValue.
]

{ #category : #magritte }
GtGitImageWorktreeOperation >> bootstrapDescription [
	<magritteDescription>
	^ MABooleanDescription new
		accessor: #bootstrap;
		label: 'Leave bootstrap branches attached';
		priority: 10;
		visible: (self fields includes: #bootstrap);
		yourself.
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> branch [
	^ branch.
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> branch: aValue [
	branch := aValue.
]

{ #category : #magritte }
GtGitImageWorktreeOperation >> branchDescription [
	<magritteDescription>
	^ self
		stringDescription: #branch
		label: 'Branch to remove'
		priority: 6.
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> cachePath [
	^ cachePath.
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> cachePath: aValue [
	cachePath := aValue.
]

{ #category : #magritte }
GtGitImageWorktreeOperation >> cachePathDescription [
	<magritteDescription>
	^ self
		stringDescription: #cachePath
		label: 'Central cache directory'
		priority: 1.
]

{ #category : #private }
GtGitImageWorktreeOperation >> configuredManager [
	| configured |
	configured := manager
			ifNil: [ GtGitImageWorktrees new. ]
			ifNotNil: [ manager configurationCopy. ].
	cachePath = configured cacheDirectoryPath
		ifFalse: [ cachePath ifNotEmpty: [ configured cacheDirectory: cachePath. ]. ].
	manifestPath = configured defaultManifestPath
		ifFalse: [ manifestPath ifNotEmpty: [ configured defaultManifest: manifestPath. ]. ].
	^ configured.
]

{ #category : #views }
GtGitImageWorktreeOperation >> contextualFormElement [
	| description memento main configuration builder expander container |
	description := self magritteDescription.
	memento := GtMagritteMemento model: self description: description.
	main := GtMagritteBuilderUtility newHorizontalGridContainer.
	configuration := GtMagritteBuilderUtility newHorizontalGridContainer.
	builder := GtMagritteElementBuilder new
			form: main;
			memento: memento;
			yourself.
	builder
		visit: (description
				reject: [ :each | #(cachePath manifestPath) includes: each accessor selector. ]).
	(GtMagritteElementBuilder new
		form: configuration;
		memento: memento;
		yourself)
		visit: (description
				select: [ :each | #(cachePath manifestPath) includes: each accessor selector. ]).
	self unavailableReason ifNil: [ builder buildActions. ].
	main requestStyle.
	configuration requestStyle.
	expander := BrExpander new
			aptitude: BrGlamorousExpanderSubtleAptitude new;
			hMatchParent;
			vFitContent;
			header: [ BrButton new
					aptitude: BrGlamorousButtonWithLabelAptitude new;
					label: 'Configuration';
					action: [ expander toggle. ]. ];
			content: [ configuration. ];
			yourself.
	container := BrVerticalPane new
			hMatchParent;
			vFitContent;
			addChild: main;
			addChild: expander;
			yourself.
	self unavailableReason
		ifNotNil: [ :reason | 
			container
				addChildFirst: (BrLabel new
						aptitude: BrGlamorousLabelAptitude new;
						text: reason;
						yourself). ].
	container userData at: GtMagritteViewModel gtMementoSymbol put: memento.
	^ container.
]

{ #category : #private }
GtGitImageWorktreeOperation >> copyForExecution [
	| copy |
	copy := self shallowCopy.
	#(cachePath manifestPath imagePath repositoryPath repositorySelection branch sourcePath outputPath basePath)
		do: [ :selector | copy perform: (selector , ':') asSymbol with: (self perform: selector) copy. ].
	^ copy.
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> deleteBranches [
	^ deleteBranches.
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> deleteBranches: aValue [
	deleteBranches := aValue.
]

{ #category : #magritte }
GtGitImageWorktreeOperation >> deleteBranchesDescription [
	<magritteDescription>
	^ MABooleanDescription new
		accessor: #deleteBranches;
		label: 'Delete selected branches after removal';
		priority: 12;
		visible: (self fields includes: #deleteBranches);
		yourself.
]

{ #category : #private }
GtGitImageWorktreeOperation >> dispatch [
	| target |
	target := self configuredManager.
	operation = #generate
		ifTrue: [ ^ target
				generateManifestFrom: sourcePath
				to: outputPath
				base: (basePath ifEmpty: [ nil. ] ifNotEmpty: [ basePath. ]). ].
	operation = #create
		ifTrue: [ ^ target
				createIn: imagePath
				manifest: manifestPath
				bootstrap: bootstrap
				force: force. ].
	operation = #attach
		ifTrue: [ ^ target attachIn: imagePath manifest: manifestPath. ].
	operation = #releaseBootstrap
		ifTrue: [ ^ target releaseBootstrapIn: imagePath manifest: manifestPath. ].
	operation = #recreate
		ifTrue: [ ^ target
				recreate: repositoryPath
				in: imagePath
				manifest: manifestPath
				force: force. ].
	operation = #removeImage
		ifTrue: [ ^ target
				removeFrom: imagePath
				repositories: self selectedRepositories
				force: force
				deleteBranches: deleteBranches. ].
	operation = #removeBranch
		ifTrue: [ ^ target
				removeBranch: branch
				repositories: self selectedRepositories
				force: force
				deleteBranches: deleteBranches. ].
	operation = #pullOrigin
		ifTrue: [ ^ target
				pullOriginFor: repositoryPath
				in: imagePath
				manifest: manifestPath. ].
	operation = #pushOrigin
		ifTrue: [ ^ target
				pushOriginFor: repositoryPath
				in: imagePath
				manifest: manifestPath. ].
	self error: 'Unknown image-worktree operation'.
]

{ #category : #private }
GtGitImageWorktreeOperation >> evaluate [
	| phase |
	phase := #configuration.
	result := [ self validateConfiguration.
		phase := #execute.
		self dispatch. ] on: Error do: [ :error | self failure: error phase: phase. ].
	^ result.
]

{ #category : #operations }
GtGitImageWorktreeOperation >> execute [
	self evaluate.
	manager ifNotNil: [ manager rememberOperationResult: result. ].
	^ result.
]

{ #category : #private }
GtGitImageWorktreeOperation >> failure: anError phase: aSymbol [
	^ GtGitImageWorktreeOperationResult new
		operation: operation;
		record: nil
			phase: aSymbol
			status: #failed
			value: anError;
		yourself.
]

{ #category : #configuration }
GtGitImageWorktreeOperation >> fields [
	operation = #generate ifTrue: [ ^ #(sourcePath outputPath basePath). ].
	operation = #removeBranch
		ifTrue: [ ^ #(cachePath branch repositorySelection force deleteBranches). ].
	operation = #removeImage
		ifTrue: [ ^ #(cachePath imagePath repositorySelection force deleteBranches). ].
	operation = #create
		ifTrue: [ ^ #(cachePath manifestPath imagePath bootstrap force). ].
	operation = #recreate
		ifTrue: [ ^ #(cachePath manifestPath imagePath repositoryPath force). ].
	(#(pullOrigin pushOrigin) includes: operation)
		ifTrue: [ ^ #(cachePath manifestPath imagePath repositoryPath). ].
	^ #(cachePath manifestPath imagePath).
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> force [
	^ force.
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> force: aValue [
	force := aValue.
]

{ #category : #magritte }
GtGitImageWorktreeOperation >> forceDescription [
	<magritteDescription>
	^ MABooleanDescription new
		accessor: #force;
		label: 'Discard uncommitted changes';
		priority: 11;
		visible: (self fields includes: #force);
		yourself.
]

{ #category : #'gt-views' }
GtGitImageWorktreeOperation >> gtMagritteFor: aView [
	<gtView>
	^ aView explicit
		title: 'Configure';
		priority: 1;
		question: 'Which target and configuration will this operation use when Run is pressed?';
		stencil: [ (sourceContext
				ifNil: [ self asGtMagritteViewModel asElement. ]
				ifNotNil: [ self contextualFormElement. ]) margin: (BlInsets all: 10). ].
]

{ #category : #'gt-views' }
GtGitImageWorktreeOperation >> gtResultFor: aView [
	<gtView>
	result ifNil: [ ^ aView empty. ].
	^ aView forward
		title: 'Result';
		priority: 2;
		question: 'What completed or failed during the last execution?';
		object: [ result. ];
		view: #gtOperationFor:.
]

{ #category : #'gt-views' }
GtGitImageWorktreeOperation >> gtStatusFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Execution';
		priority: 5;
		question: 'Is this operation running, and what result did it retain?';
		items: [ {{'Operation'.
					self operationLabel}.
				{'Running'.
					self isRunning}.
				{'Result'.
					result}}. ];
		column: 'Property' text: #first;
		column: 'Value' text: #second;
		send: #last;
		updateWhen: GtGitImageWorktreesChanged in: [ manager announcer. ].
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> imagePath [
	^ imagePath.
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> imagePath: aValue [
	imagePath := aValue.
]

{ #category : #magritte }
GtGitImageWorktreeOperation >> imagePathDescription [
	<magritteDescription>
	^ self
		stringDescription: #imagePath
		label: 'Image directory'
		priority: 3.
]

{ #category : #initialization }
GtGitImageWorktreeOperation >> initialize [
	super initialize.
	operation := #create.
	cachePath := ''.
	manifestPath := ''.
	imagePath := ''.
	repositoryPath := ''.
	repositorySelection := ''.
	branch := ''.
	sourcePath := ''.
	outputPath := ''.
	basePath := ''.
	bootstrap := false.
	force := false.
	deleteBranches := false.
	running := false.
	executionLock := Mutex new.
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> isRunning [
	^ running.
]

{ #category : #magritte }
GtGitImageWorktreeOperation >> magritteAcceptAction [
	<magritteActionDescription>
	^ MAActionDescription new
		label: (operation = #pushOrigin
				ifTrue: [ 'Review push'. ]
				ifFalse: [ 'Run ' , self operationLabel. ]);
		isLabelVisible: true;
		priority: 10;
		action: (GtMagritteAction new
				beInUIProcess;
				action: [ :model :button :memento :description | 
					memento commit.
					model startFrom: button. ]);
		beEnabledOnValidAndInactiveOverallStatus;
		beToolbarAction;
		yourself.
]

{ #category : #magritte }
GtGitImageWorktreeOperation >> magritteDescription [
	^ super magritteDescription select: #isVisible.
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> manager [
	^ manager.
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> manager: aManager [
	manager := aManager.
	cachePath := manager cacheDirectoryPath.
	manifestPath := manager defaultManifestPath.
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> manifestPath [
	^ manifestPath.
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> manifestPath: aValue [
	manifestPath := aValue.
]

{ #category : #magritte }
GtGitImageWorktreeOperation >> manifestPathDescription [
	<magritteDescription>
	^ self
		stringDescription: #manifestPath
		label: 'Manifest file'
		priority: 2.
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> operation [
	^ operation.
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> operation: aSymbol [
	(self class specifications anySatisfy: [ :each | each first = aSymbol. ])
		ifFalse: [ self error: 'Unknown image-worktree operation'. ].
	operation := aSymbol.
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> operationLabel [
	^ self specification second.
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> operationSummary [
	^ self specification third.
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> outputPath [
	^ outputPath.
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> outputPath: aValue [
	outputPath := aValue.
]

{ #category : #magritte }
GtGitImageWorktreeOperation >> outputPathDescription [
	<magritteDescription>
	^ self
		stringDescription: #outputPath
		label: 'Output manifest file'
		priority: 2.
]

{ #category : #printing }
GtGitImageWorktreeOperation >> printOn: aStream [
	aStream nextPutAll: self operationLabel.
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> promise [
	^ promise.
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> repositoryPath [
	^ repositoryPath.
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> repositoryPath: aValue [
	repositoryPath := aValue.
]

{ #category : #magritte }
GtGitImageWorktreeOperation >> repositoryPathDescription [
	<magritteDescription>
	^ self
		stringDescription: #repositoryPath
		label: 'Repository (owner/repo)'
		priority: 4.
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> repositorySelection [
	^ repositorySelection.
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> repositorySelection: aValue [
	repositorySelection := aValue.
]

{ #category : #magritte }
GtGitImageWorktreeOperation >> repositorySelectionDescription [
	<magritteDescription>
	^ self
		stringDescription: #repositorySelection
		label: 'Repositories, one owner/repo per line (empty means all)'
		priority: 5.
]

{ #category : #configuration }
GtGitImageWorktreeOperation >> requiredFields [
	^ self fields
		reject: [ :each | #(basePath repositorySelection bootstrap force deleteBranches) includes: each. ].
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> result [
	^ result.
]

{ #category : #'contextual operations' }
GtGitImageWorktreeOperation >> reviewPushFrom: anElement [
	| configured workspace matches request |
	self validateConfiguration.
	configured := self configuredManager.
	workspace := configured workspaceIn: imagePath.
	matches := configured registrations
			select: [ :registration | 
				registration repositoryPath = repositoryPath
					and: [ registration workspaceDirectory notNil
							and: [ (configured normalizedDirectory: registration workspaceDirectory parent)
									= (configured normalizedDirectory: workspace directory). ]. ]. ].
	matches size = 1
		ifFalse: [ self error: 'Select one unambiguous checkout before reviewing Push.'. ].
	request := GtGitImageWorktreePushOperation new
			manager: manager;
			operation: #pushOrigin;
			cachePath: cachePath;
			manifestPath: manifestPath;
			sourceContext: matches first;
			yourself.
	matches first prefillOperationRequest: request.
	^ anElement phlow spawnObject: request.
]

{ #category : #configuration }
GtGitImageWorktreeOperation >> selectedRepositories [
	^ (repositorySelection lines collect: #trimBoth) reject: #isEmpty.
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> sourceContext [
	^ sourceContext.
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> sourceContext: anObject [
	sourceContext := anObject.
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> sourcePath [
	^ sourcePath.
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> sourcePath: aValue [
	sourcePath := aValue.
]

{ #category : #magritte }
GtGitImageWorktreeOperation >> sourcePathDescription [
	<magritteDescription>
	^ self
		stringDescription: #sourcePath
		label: 'Source Iceberg or image directory'
		priority: 1.
]

{ #category : #accessing }
GtGitImageWorktreeOperation >> specification [
	^ self class specifications detect: [ :each | each first = operation. ].
]

{ #category : #operations }
GtGitImageWorktreeOperation >> startFrom: anElement [
	(operation = #pushOrigin and: [ self class = GtGitImageWorktreeOperation. ])
		ifTrue: [ ^ self reviewPushFrom: anElement. ].
	^ self
		startWithCompletion: [ :completed | 
			BlTaskAction
				enqueueElement: anElement
				action: [ anElement phlow fireToolUpdateWish.
					anElement phlow spawnObject: completed. ]. ].
]

{ #category : #operations }
GtGitImageWorktreeOperation >> startWithCompletion: completion [
	^ executionLock
		critical: [ running
				ifTrue: [ promise. ]
				ifFalse: [ | execution job |
					execution := self copyForExecution.
					running := true.
					[ job := GtJob
							block: [ :aJob | 
								| outcome |
								aJob label: self operationLabel.
								[ outcome := execution evaluate. ]
									ensure: [ executionLock
											critical: [ result := execution result.
												running := false. ]. ].
								manager ifNotNil: [ manager rememberOperationResult: outcome. ].
								completion cull: outcome.
								outcome. ].
					GtNotificationJob new
						summaryClass: GtSingleJobNotificationSummary;
						job: job;
						registerNotifications.
					promise := [ job run. ] asAsyncPromise
							errorHandler: AsyncPassExceptionHandler new;
							yourself. ]
						on: Error
						do: [ :error | 
							result := self failure: error phase: #schedule.
							running := false.
							manager ifNotNil: [ manager rememberOperationResult: result. ].
							promise := [ completion cull: result.
								result. ] asAsyncPromise. ].
					promise. ]. ].
]

{ #category : #magritte }
GtGitImageWorktreeOperation >> stringDescription: selector label: label priority: priority [
	| description |
	description := (selector = #repositorySelection
			ifTrue: [ MAMemoDescription new
					lineCount: 3;
					yourself. ]
			ifFalse: [ MAStringDescription new. ])
			accessor: selector;
			label: label;
			priority: priority;
			visible: (self fields includes: selector);
			yourself.
	(self requiredFields includes: selector) ifTrue: [ description beRequired. ].
	^ description.
]

{ #category : #'contextual operations' }
GtGitImageWorktreeOperation >> unavailableReason [
	^ sourceContext
		ifNotNil: [ sourceContext operationUnavailableReasonFor: operation. ].
]

{ #category : #configuration }
GtGitImageWorktreeOperation >> validateConfiguration [
	manager ifNil: [ self error: 'An owning manager is required'. ].
	self requiredFields
		do: [ :selector | 
			(self perform: selector) trimBoth
				ifEmpty: [ self error: 'Required field is empty: ' , selector. ]. ].
]

{ #category : #private }
GtGitImageWorktreeOperation >> validateConfigurationMemento: aMemento [
	aMemento validate.
	self requiredFields
		do: [ :selector | 
			| description value |
			description := aMemento magritteDescription
					detect: [ :each | each accessor selector = selector. ].
			value := aMemento readUsing: description.
			(value isNil or: [ value trimBoth isEmpty. ])
				ifTrue: [ MARequiredError
						description: description
						signal: 'Required field is empty: ' , selector. ]. ].
]
