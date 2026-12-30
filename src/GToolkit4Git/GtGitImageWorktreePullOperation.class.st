Class {
	#name : #GtGitImageWorktreePullOperation,
	#superclass : #GtGitImageWorktreeOperation,
	#instVars : [
		'targets',
		'configurationMemento'
	],
	#category : #'GToolkit4Git-Model'
}

{ #category : #'integration operations' }
GtGitImageWorktreePullOperation >> actionVerb [
	^ 'pull'.
]

{ #category : #views }
GtGitImageWorktreePullOperation >> contextualFormElement [
	| element |
	element := super contextualFormElement.
	configurationMemento := element userData
			at: GtMagritteViewModel gtMementoSymbol.
	^ element.
]

{ #category : #'pull operations' }
GtGitImageWorktreePullOperation >> copyForExecution [
	| copy |
	copy := super copyForExecution.
	copy
		targets: (self targets
				collect: [ :each | 
					each shallowCopy
						registration: each registration shallowCopy;
						yourself. ]).
	^ copy.
]

{ #category : #'pull operations' }
GtGitImageWorktreePullOperation >> dispatch [
	| selected targetManager outcome failure failedTarget seen |
	selected := self targets select: #selected.
	selected
		ifEmpty: [ self error: 'Select at least one checkout to ' , self actionVerb , '.'. ].
	targetManager := self configuredManager.
	outcome := self resultClass new
			operation: operation;
			yourself.
	^ targetManager
		withCacheLockDo: [ seen := Set new.
			failure := nil.
			selected
				do: [ :target | 
					failure
						ifNil: [ [ failedTarget := target.
							(seen includes: target registration checkoutDirectory)
								ifTrue: [ self error: 'Selected checkout appears more than once; resolve registrations.'. ].
							seen add: target registration checkoutDirectory.
							self validateTarget: target with: targetManager. ]
								on: Error
								do: [ :error | failure := error. ]. ]. ].
			failure
				ifNil: [ [ self validateSelectedTargets: selected. ]
						on: Error
						do: [ :error | 
							failure := error.
							failedTarget := selected first. ]. ].
			failure
				ifNotNil: [ selected
						do: [ :target | 
							outcome
								addTarget: target
								status: (target == failedTarget
										ifTrue: [ #failed. ]
										ifFalse: [ #notRun. ])
								value: (target == failedTarget
										ifTrue: [ failure. ]
										ifFalse: [ 'Not run: target preflight failed. No rollback is implied.'. ]). ]. ]
				ifNil: [ selected
						do: [ :target | 
							failure
								ifNotNil: [ outcome
										addTarget: target
										status: #notRun
										value: 'Not run: an earlier checkout failed. Completed operations are retained.'. ]
								ifNil: [ | completed |
									completed := [ self executeTarget: target with: targetManager. ]
											on: Error
											do: [ :error | self failure: error phase: #preflight. ].
									outcome
										addTarget: target
										status: (completed isSuccess
												ifTrue: [ #completed. ]
												ifFalse: [ #failed. ])
										value: completed.
									completed isSuccess ifFalse: [ failure := completed. ]. ]. ]. ].
			outcome. ].
]

{ #category : #'integration operations' }
GtGitImageWorktreePullOperation >> executeTarget: target with: targetManager [
	targetManager validatePullRegistration: target registration.
	(targetManager pullIntegrationRefFor: target registration)
		= target integrationRef
		ifFalse: [ self error: 'Integration destination changed before execution.'. ].
	^ targetManager
		pullOriginFor: target registration repositoryPath
		in: target registration workspaceDirectory parent
		manifest: manifestPath
		expectedDestination: {target originUrl.
				target integrationRef}.
]

{ #category : #'pull operations' }
GtGitImageWorktreePullOperation >> fields [
	^ #(cachePath manifestPath).
]

{ #category : #views }
GtGitImageWorktreePullOperation >> gtActionRefreshTargetsFor: anAction [
	<gtAction>
	^ anAction button
		label: 'Refresh targets';
		priority: 2;
		tooltip: 'Apply pending Configuration edits, then re-read registrations and review the selection';
		action: [ :button | 
			[ self refreshTargets.
			button phlow fireCurrentToolUpdateWish. ]
				on: MAValidationError
				do: [ :error | button phlow spawnObject: error. ]. ].
]

{ #category : #views }
GtGitImageWorktreePullOperation >> gtMagritteFor: aView [
	<gtView>
	^ aView explicit
		title: 'Configure';
		priority: 1;
		question: 'Which exact checkouts and inherited configuration will be used for this pull?';
		stencil: [ | pane reasons |
			reasons := (self targets collect: #unavailableReason) reject: #isNil.
			pane := BrVerticalPane new
					hMatchParent;
					vMatchParent.
			reasons
				ifNotEmpty: [ pane
						addChild: (BrLabel new
								aptitude: BrGlamorousLabelAptitude new;
								text: ('; ' join: reasons asSet asArray);
								yourself). ].
			pane
				addChild: ((self gtTargetsFor: GtPhlowView empty) asElement height: 220);
				addChild: self contextualFormElement;
				yourself. ].
]

{ #category : #views }
GtGitImageWorktreePullOperation >> gtTargetsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Pull targets';
		priority: 2;
		withHorizontalScrolling;
		question: 'Which exact checkouts are selected, where will they integrate, and which are unavailable?';
		items: [ self targets. ];
		column: 'Pull'
			stencil: [ :target | 
				BrCheckbox new
					aptitude: BrGlamorousCheckboxAptitude new;
					checked: target selected;
					enabled: target isReady;
					whenCheckedDo: [ target selected: true. ];
					whenUncheckedDo: [ target selected: false. ];
					yourself. ]
			width: 50;
		column: 'Repository'
			text: [ :target | target registration repositoryPath. ]
			width: 140;
		column: 'Checkout'
			text: [ :target | target registration checkoutDirectory fullName. ]
			width: 340;
		column: 'Fetch origin'
			text: [ :target | target originUrl ifNil: [ ''. ]. ]
			width: 280;
		column: 'Origin integration branch'
			text: [ :target | target integrationRef ifNil: [ ''. ]. ]
			width: 240;
		column: 'Unavailable reason'
			text: [ :target | target unavailableReason ifNil: [ ''. ]. ]
			width: 450;
		send: #registration.
]

{ #category : #'pull operations' }
GtGitImageWorktreePullOperation >> isReady [
	^ self targets notEmpty and: [ self targets allSatisfy: #isReady. ].
]

{ #category : #'pull operations' }
GtGitImageWorktreePullOperation >> refreshTargets [
	configurationMemento
		ifNotNil: [ configurationMemento validate.
			self requiredFields
				do: [ :selector | 
					| description value |
					description := configurationMemento magritteDescription
							detect: [ :each | each accessor selector = selector. ].
					value := configurationMemento readUsing: description.
					(value isNil or: [ value trimBoth isEmpty. ])
						ifTrue: [ MARequiredError
								description: description
								signal: 'Required field is empty: ' , selector. ]. ].
			configurationMemento commit. ].
	targets := nil.
	^ self targets.
]

{ #category : #'integration operations' }
GtGitImageWorktreePullOperation >> resultClass [
	^ GtGitImageWorktreePullResult.
]

{ #category : #'integration operations' }
GtGitImageWorktreePullOperation >> targetClass [
	^ GtGitImageWorktreePullTarget.
]

{ #category : #accessing }
GtGitImageWorktreePullOperation >> targets [
	^ targets
		ifNil: [ | configured registrations error |
			configured := self configuredManager.
			[ registrations := configured registrations. ]
				on: Error
				do: [ :exception | error := exception messageText. ].
			targets := sourceContext pullRegistrations
					collect: [ :registration | 
						| target |
						target := self targetClass new
								registration: registration;
								yourself.
						error
							ifNil: [ target prepareWith: configured registrations: registrations. ]
							ifNotNil: [ target unavailableReason: error. ].
						target
							selected: (target isReady or: [ sourceContext isKindOf: GtGitImageRegisteredWorktree. ]).
						target. ]. ].
]

{ #category : #accessing }
GtGitImageWorktreePullOperation >> targets: aCollection [
	targets := aCollection.
]

{ #category : #'pull operations' }
GtGitImageWorktreePullOperation >> unavailableReason [
	^ (sourceContext isKindOf: GtGitImageRegisteredWorktree)
		ifTrue: [ sourceContext operationUnavailableReasonFor: #pullOrigin. ]
		ifFalse: [ nil. ].
]

{ #category : #'integration operations' }
GtGitImageWorktreePullOperation >> validateSelectedTargets: selected [
	^ self.
]

{ #category : #'pull operations' }
GtGitImageWorktreePullOperation >> validateTarget: target with: targetManager [
	| validated |
	validated := target shallowCopy prepareWith: targetManager.
	validated isReady ifFalse: [ self error: validated unavailableReason. ].
	(target integrationRef notNil
		and: [ target integrationRef ~= validated integrationRef
				or: [ target originUrl ~= validated originUrl. ]. ])
		ifTrue: [ self error: 'Integration destination changed; refresh and review the targets.'. ].
	target
		integrationRef: validated integrationRef;
		originUrl: validated originUrl;
		unavailableReason: nil.
]
