"
I confirm removal of a nonempty selection from captured exact checkout registrations. I inherit native asynchronous jobs, configuration and retained outcomes. I freeze the reviewed image and target identities and validate current ownership and registrations under the same cache lock as removal. Empty selection never means all.
"
Class {
	#name : #GtGitImageWorktreeRemoveOperation,
	#superclass : #GtGitImageWorktreeOperation,
	#instVars : [
		'targets',
		'reviewedImagePath',
		'reviewedTargets'
	],
	#category : #'GToolkit4Git-Model'
}

{ #category : #private }
GtGitImageWorktreeRemoveOperation >> contextualFormElement [
	| form pane table |
	form := super contextualFormElement.
	table := (self gtTargetsFor: GtPhlowView empty) asElement.
	table height: 220.
	pane := BrVerticalPane new
			hMatchParent;
			vFitContent;
			addChild: table;
			addChild: form;
			yourself.
	^ pane.
]

{ #category : #private }
GtGitImageWorktreeRemoveOperation >> copyForExecution [
	| copy |
	copy := super copyForExecution.
	copy targets: (targets collect: #copyForExecution).
	^ copy.
]

{ #category : #execution }
GtGitImageWorktreeRemoveOperation >> dispatch [
	| targetManager selected paths |
	targetManager := self configuredManager.
	(targetManager normalizedDirectory: imagePath)
		= (targetManager normalizedDirectory: reviewedImagePath)
		ifFalse: [ self error: 'Removal image changed; reopen the request.'. ].
	selected := targets select: #selected.
	selected
		ifEmpty: [ self error: 'Select at least one exact checkout; nothing was removed.'. ].
	selected
		do: [ :each | each validateWith: targetManager image: reviewedImagePath. ].
	selected
		do: [ :each | 
			(reviewedTargets includes: each identity)
				ifFalse: [ self error: 'Removal selection broadened or changed; reopen the request.'. ]. ].
	paths := selected collect: [ :each | each registration repositoryPath. ].
	paths asSet size = paths size
		ifFalse: [ self error: 'Duplicate removal targets; reopen the request.'. ].
	^ targetManager
		withCacheLockDo: [ selected
				do: [ :each | each validateWith: targetManager image: reviewedImagePath. ].
			targetManager
				removeFrom: imagePath
				repositories: paths
				force: force
				deleteBranches: deleteBranches. ].
]

{ #category : #accessing }
GtGitImageWorktreeRemoveOperation >> fields [
	^ #(cachePath imagePath force deleteBranches).
]

{ #category : #'gt-views' }
GtGitImageWorktreeRemoveOperation >> gtMagritteFor: aView [
	<gtView>
	^ (super gtMagritteFor: aView)
		question: 'Which exact selected checkouts, Force and branch deletion settings are confirmed before removal?'.
]

{ #category : #'gt-views' }
GtGitImageWorktreeRemoveOperation >> gtTargetsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Removal targets';
		priority: 2;
		withHorizontalScrolling;
		question: 'Which exact checkouts are selected for removal and which are unavailable?';
		items: [ targets. ];
		column: 'Remove'
			stencil: [ :target | 
				BrCheckbox new
					aptitude: BrGlamorousCheckboxAptitude new;
					checked: target selected;
					enabled: target isReady;
					whenCheckedDo: [ target selected: true. ];
					whenUncheckedDo: [ target selected: false. ];
					yourself. ]
			width: 65;
		column: 'Repository'
			text: [ :each | each registration repositoryPath. ]
			width: 150;
		column: 'Exact checkout'
			text: [ :each | each registration checkoutDirectory fullName. ]
			width: 600;
		column: 'Image branch affected by deletion'
			text: [ 'gt-images/' , reviewedImagePath asFileReference basename. ]
			width: 220;
		column: 'Unavailable reason'
			text: [ :each | each unavailableReason ifNil: [ ''. ]. ]
			width: 400;
		send: #registration.
]

{ #category : #magritte }
GtGitImageWorktreeRemoveOperation >> imagePathDescription [
	<magritteDescription>
	^ super imagePathDescription
		beReadOnly;
		yourself.
]

{ #category : #magritte }
GtGitImageWorktreeRemoveOperation >> magritteAcceptAction [
	<magritteActionDescription>
	^ super magritteAcceptAction
		label: 'Remove selected checkouts';
		yourself.
]

{ #category : #accessing }
GtGitImageWorktreeRemoveOperation >> sourceContext: anObject [
	| registrations |
	super sourceContext: anObject.
	reviewedImagePath := (anObject isKindOf: GtGitImageRegisteredWorktree)
			ifTrue: [ anObject workspaceDirectory parent fullName. ]
			ifFalse: [ anObject directory fullName. ].
	registrations := (anObject isKindOf: GtGitImageRegisteredWorktree)
			ifTrue: [ {anObject}. ]
			ifFalse: [ anObject currentWorktrees. ].
	targets := registrations
			collect: [ :each | 
				GtGitImageWorktreeRemovalTarget new
					registration: each;
					prepareWith: manager image: reviewedImagePath;
					yourself. ].
	reviewedTargets := targets
			collect: [ :each | each identity collect: [ :value | value copy. ]. ].
]

{ #category : #accessing }
GtGitImageWorktreeRemoveOperation >> targets [
	^ targets.
]

{ #category : #accessing }
GtGitImageWorktreeRemoveOperation >> targets: aCollection [
	targets := aCollection.
]

{ #category : #accessing }
GtGitImageWorktreeRemoveOperation >> unavailableReason [
	^ targets isEmpty
		ifTrue: [ 'No registered checkouts are available to select.'. ]
		ifFalse: [ nil. ].
]
