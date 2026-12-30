"
I present an explicit Push confirmation for selected committed image history. I reuse the pull request's shared batch scheduling and configuration machinery, while retaining effective push and fetch destinations and rejecting selected destination collisions before scheduling. Opening me never publishes.
"
Class {
	#name : #GtGitImageWorktreePushOperation,
	#superclass : #GtGitImageWorktreePullOperation,
	#category : #'GToolkit4Git-Model'
}

{ #category : #'integration operations' }
GtGitImageWorktreePushOperation >> actionVerb [
	^ 'push'.
]

{ #category : #'integration operations' }
GtGitImageWorktreePushOperation >> executeTarget: target with: targetManager [
	self validateTarget: target with: targetManager.
	^ targetManager
		pushOriginFor: target registration repositoryPath
		in: target registration workspaceDirectory parent
		manifest: manifestPath
		expectedDestination: target expectedDestination.
]

{ #category : #views }
GtGitImageWorktreePushOperation >> gtMagritteFor: aView [
	<gtView>
	^ aView explicit
		title: 'Confirm push';
		priority: 1;
		question: 'Which committed checkout history and exact origin destinations will Push publish?';
		stencil: [ | pane |
			pane := BrVerticalPane new
					hMatchParent;
					vMatchParent.
			pane
				addChild: (BrLabel new
						aptitude: BrGlamorousLabelAptitude new;
						text: 'Uncommitted checkout changes are excluded.';
						yourself).
			pane
				addChild: (BrLabel new
						aptitude: BrGlamorousLabelAptitude new;
						text: 'Push committed image history to selected origin branches.';
						yourself).
			pane
				addChild: ((self gtTargetsFor: GtPhlowView empty) asElement height: 240);
				addChild: self contextualFormElement;
				yourself. ].
]

{ #category : #views }
GtGitImageWorktreePushOperation >> gtTargetsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Push targets';
		priority: 2;
		withHorizontalScrolling;
		question: 'Which checkouts, commits and effective push destinations are selected, including collisions?';
		items: [ self targets. ];
		column: 'Push'
			stencil: [ :target | 
				| checkbox |
				checkbox := BrCheckbox new
						aptitude: BrGlamorousCheckboxAptitude new;
						checked: target selected;
						enabled: target isReady;
						yourself.
				checkbox
					whenCheckedDo: [ target selected: true.
						checkbox phlow fireViewUpdateWish. ];
					whenUncheckedDo: [ target selected: false.
						checkbox phlow fireViewUpdateWish. ].
				checkbox. ]
			width: 50;
		column: 'Repository'
			text: [ :target | target registration repositoryPath. ]
			width: 140;
		column: 'Checkout'
			text: [ :target | target registration checkoutDirectory fullName. ]
			width: 300;
		column: 'Commit'
			text: [ :target | target registration head. ]
			width: 130;
		column: 'Push origin'
			text: [ :target | target originUrl ifNil: [ ''. ]. ]
			width: 280;
		column: 'Origin branch'
			text: [ :target | target integrationRef ifNil: [ ''. ]. ]
			width: 240;
		column: 'Fetch origin'
			text: [ :target | target fetchOriginUrl ifNil: [ ''. ]. ]
			width: 280;
		column: 'Issue'
			text: [ :target | self issueFor: target. ]
			width: 450;
		send: #registration.
]

{ #category : #'integration operations' }
GtGitImageWorktreePushOperation >> issueFor: target [
	target unavailableReason ifNotNil: [ ^ target unavailableReason. ].
	(target selected
		and: [ (self targets
				count: [ :each | each selected and: [ each destinationKey = target destinationKey. ]. ])
				> 1. ])
		ifTrue: [ ^ 'Duplicate selected push destination; deselect a checkout or reconfigure.'. ].
	^ ''.
]

{ #category : #magritte }
GtGitImageWorktreePushOperation >> magritteAcceptAction [
	<magritteActionDescription>
	| description |
	description := super magritteAcceptAction.
	description label: 'Push'.
	^ description.
]

{ #category : #'integration operations' }
GtGitImageWorktreePushOperation >> resultClass [
	^ GtGitImageWorktreePushResult.
]

{ #category : #'integration operations' }
GtGitImageWorktreePushOperation >> startWithCompletion: completion [
	self isRunning ifFalse: [ self validateConfirmation. ].
	^ super startWithCompletion: completion.
]

{ #category : #'integration operations' }
GtGitImageWorktreePushOperation >> targetClass [
	^ GtGitImageWorktreePushTarget.
]

{ #category : #'integration operations' }
GtGitImageWorktreePushOperation >> validateConfirmation [
	| selected |
	selected := self targets select: #selected.
	selected ifEmpty: [ self error: 'Select at least one checkout to push.'. ].
	(selected anySatisfy: [ :target | target isReady not. ])
		ifTrue: [ self error: 'Resolve unavailable push targets and refresh before Push.'. ].
	self validateSelectedTargets: selected.
]

{ #category : #'integration operations' }
GtGitImageWorktreePushOperation >> validateSelectedTargets: selected [
	| keys |
	keys := selected collect: #destinationKey.
	keys asSet size = keys size
		ifFalse: [ self
				error: 'Duplicate selected push destinations; deselect or reconfigure the colliding checkouts.'. ].
]

{ #category : #'integration operations' }
GtGitImageWorktreePushOperation >> validateTarget: target with: targetManager [
	| validated |
	validated := target shallowCopy prepareWith: targetManager.
	validated isReady ifFalse: [ self error: validated unavailableReason. ].
	(target integrationRef notNil
		and: [ target expectedDestination ~= validated expectedDestination. ])
		ifTrue: [ self error: 'Push destination changed; refresh and review the targets.'. ].
	target
		integrationRef: validated integrationRef;
		originUrl: validated originUrl;
		fetchOriginUrl: validated fetchOriginUrl;
		originKey: validated originKey;
		unavailableReason: nil.
]
