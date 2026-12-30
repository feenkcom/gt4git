"
I confirm every manifest entry for one image before attaching its image branches. Independent reviewed and execution snapshots are revalidated against the backend's actual manifest under its existing cache lock. Opening is read-only; transitions preserve files and retain per-entry outcomes.
"
Class {
	#name : #GtGitImageWorktreeAttachOperation,
	#superclass : #GtGitImageWorktreeOperation,
	#instVars : [
		'reviewedConfiguration',
		'reviewedContents',
		'reviewedEntries',
		'reviewedState',
		'targets',
		'reviewError',
		'configurationMemento'
	],
	#category : #'GToolkit4Git-Model'
}

{ #category : #accessing }
GtGitImageWorktreeAttachOperation >> configurationWith: aManager [
	^ self
		copyScopeValue: {cachePath.
				manifestPath.
				imagePath.
				(aManager normalizedDirectory: aManager cacheDirectory) fullName.
				(aManager normalizedDirectory: manifestPath) fullName.
				(aManager workspaceIn: imagePath) directory fullName.
				manager cacheDirectoryPath.
				manager defaultManifestPath}.
]

{ #category : #accessing }
GtGitImageWorktreeAttachOperation >> contextualFormElement [
	| element |
	element := super contextualFormElement.
	configurationMemento := element userData
			at: GtMagritteViewModel gtMementoSymbol.
	^ element.
]

{ #category : #accessing }
GtGitImageWorktreeAttachOperation >> copyForExecution [
	| copy |
	copy := super copyForExecution.
	copy detachReviewedScope.
	^ copy.
]

{ #category : #accessing }
GtGitImageWorktreeAttachOperation >> copyScopeValue: anObject [
	^ GtGitImageWorktreeBranchRemovalTarget new copyScopeValue: anObject.
]

{ #category : #accessing }
GtGitImageWorktreeAttachOperation >> destinationFor: entry state: state workspace: workspace [
	^ 'refs/heads/' , workspace imageBranch.
]

{ #category : #accessing }
GtGitImageWorktreeAttachOperation >> detachReviewedScope [
	reviewedConfiguration := self copyScopeValue: reviewedConfiguration.
	reviewedContents := reviewedContents copy.
	reviewedEntries := self copyScopeValue: reviewedEntries.
	reviewedState := self copyScopeValue: reviewedState.
	targets := self copyScopeValue: targets.
	reviewError := reviewError copy.
	configurationMemento := nil.
]

{ #category : #accessing }
GtGitImageWorktreeAttachOperation >> dispatch [
	| targetManager |
	targetManager := self configuredManager.
	reviewError
		ifNotNil: [ self
				error: 'Refresh and review ' , self transitionLabel , ' targets: ' , reviewError. ].
	(self configurationWith: targetManager) = reviewedConfiguration
		ifFalse: [ self
				error: self transitionLabel , ' configuration changed; refresh and review targets.'. ].
	^ targetManager
		runOperation: self transitionOperation
		in: imagePath
		manifest: manifestPath
		creating: false
		centralEntries: [ :entries | 
			self validateReviewedEntries: entries with: targetManager.
			entries. ]
		do: [ :entries :workspace :outcome | 
			workspace directory fullName = reviewedConfiguration sixth
				ifFalse: [ self
						error: self transitionLabel , ' resolved image changed; refresh and review targets.'. ].
			targetManager
				transitionEntries: entries
				workspace: workspace
				result: outcome
				release: self releasesBootstrap. ].
]

{ #category : #accessing }
GtGitImageWorktreeAttachOperation >> entrySignatures: entries [
	^ self
		copyScopeValue: (entries
				collect: [ :entry | 
					{entry repositoryPath.
						entry originUrl.
						entry buildRef.
						entry bootstrapAlias}. ]).
]

{ #category : #accessing }
GtGitImageWorktreeAttachOperation >> fields [
	^ #(cachePath manifestPath imagePath).
]

{ #category : #accessing }
GtGitImageWorktreeAttachOperation >> gtActionRefreshTargetsFor: anAction [
	<gtAction>
	^ anAction button
		label: 'Refresh targets';
		priority: 2;
		tooltip: 'Apply staged Configuration and review every manifest entry again';
		action: [ :button | 
			[ self refreshTargets.
			button phlow fireCurrentToolUpdateWish. ]
				on: MAValidationError
				do: [ :error | button phlow spawnObject: error. ]. ].
]

{ #category : #accessing }
GtGitImageWorktreeAttachOperation >> gtMagritteFor: aView [
	<gtView>
	^ aView explicit
		title: 'Configure';
		priority: 1;
		question: 'Which image, manifest and complete set of branch transitions are confirmed before Attach?';
		stencil: [ BrVerticalPane new
				hMatchParent;
				vMatchParent;
				addChild: ((self gtTargetsFor: GtPhlowView empty) asElement height: 240);
				addChild: self contextualFormElement;
				yourself. ].
]

{ #category : #accessing }
GtGitImageWorktreeAttachOperation >> gtTargetsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Attach targets';
		priority: 2;
		withHorizontalScrolling;
		question: 'What exact checkout, destination, build ref and integration-setting effect does every reviewed entry have, and is the whole operation blocked?';
		items: [ self targets. ];
		column: 'Repository'
			text: #first
			width: 140;
		column: 'Intended transition'
			text: #sixth
			width: 560;
		column: 'Current HEAD branch'
			text: #third
			width: 240;
		column: 'Destination branch'
			text: #fourth
			width: 240;
		column: 'Exact checkout'
			text: #second
			width: 500;
		column: 'Build ref'
			text: #fifth
			width: 240;
		column: 'Integration setting effect'
			text: [ :row | row at: 9. ]
			width: 480;
		column: 'HEAD commit'
			text: [ :row | row seventh ifNil: [ ''. ]. ]
			width: 280;
		column: 'Image branch tip'
			text: [ :row | row eighth ifNil: [ ''. ]. ]
			width: 280.
]

{ #category : #accessing }
GtGitImageWorktreeAttachOperation >> imagePathDescription [
	<magritteDescription>
	^ super imagePathDescription
		beReadOnly;
		yourself.
]

{ #category : #accessing }
GtGitImageWorktreeAttachOperation >> integrationEffectFor: entry [
	^ (entry buildRef beginsWith: 'refs/remotes/origin/')
		ifTrue: [ 'Set explicit integration to ' , entry buildRef. ]
		ifFalse: [ 'Clear explicit integration setting'. ].
]

{ #category : #accessing }
GtGitImageWorktreeAttachOperation >> magritteAcceptAction [
	<magritteActionDescription>
	^ super magritteAcceptAction
		label: 'Attach image branches';
		yourself.
]

{ #category : #accessing }
GtGitImageWorktreeAttachOperation >> refreshTargets [
	| targetManager entries workspace states blockers |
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
	reviewError := nil.
	targets := #().
	[ self validateConfiguration.
	targetManager := self configuredManager.
	workspace := targetManager workspaceIn: imagePath.
	reviewedConfiguration := self configurationWith: targetManager.
	reviewedContents := manifestPath asFileReference contents copy.
	entries := targetManager parseManifest: reviewedContents.
	reviewedEntries := self entrySignatures: entries.
	states := entries
			collect: [ :entry | 
				self
					stateFor: entry
					manager: targetManager
					workspace: workspace. ].
	reviewedState := self copyScopeValue: states.
	blockers := states collect: [ :state | state at: 15. ] thenReject: #isNil.
	blockers
		ifNotEmpty: [ reviewError := self transitionLabel
					, ' blocked for every manifest entry; no transitions will run. Resolve central preflight and refresh targets: '
					, ('; ' join: blockers asSet asArray). ].
	targets := entries
			with: states
			collect: [ :entry :state | 
				| transition integration |
				transition := reviewError
						ifNotNil: [ 'Blocked: no transitions until central preflight is resolved and targets refreshed'. ]
						ifNil: [ self
								transitionFor: entry
								state: state
								workspace: workspace. ].
				integration := (#('Skip' 'Will fail' 'Unavailable' 'Blocked')
						anySatisfy: [ :prefix | transition beginsWith: prefix. ])
						ifTrue: [ 'No integration setting change'. ]
						ifFalse: [ self integrationEffectFor: entry. ].
				{entry repositoryPath copy.
					(state at: 1) copy.
					(state at: 6) copy.
					self
						destinationFor: entry
						state: state
						workspace: workspace.
					entry buildRef copy.
					transition.
					(state at: 7) copy.
					(state at: 8) copy.
					integration}. ]. ]
		on: Error
		do: [ :error | reviewError := error messageText copy. ].
	^ self targets.
]

{ #category : #accessing }
GtGitImageWorktreeAttachOperation >> releasesBootstrap [
	^ false.
]

{ #category : #accessing }
GtGitImageWorktreeAttachOperation >> reviewedRegistrations: registrations forCheckout: checkout [
	^ registrations.
]

{ #category : #accessing }
GtGitImageWorktreeAttachOperation >> sourceContext: anObject [
	(anObject isKindOf: GtGitImageWorkspace)
		ifFalse: [ self error: self transitionLabel , ' requires an inspected image workspace.'. ].
	sourceContext := anObject.
	imagePath := anObject directory fullName copy.
	self refreshTargets.
]

{ #category : #accessing }
GtGitImageWorktreeAttachOperation >> stateFor: entry manager: aManager workspace: workspace [
	| repository checkout owned registrations current head tip config centralError preflightError |
	repository := aManager
			normalizedDirectory: aManager cacheDirectory / entry repositoryPath.
	checkout := workspace gitrepsDirectory / entry repositoryPath.
	owned := aManager checkoutAt: checkout belongsTo: repository.
	registrations := #().
	current := ''.
	head := nil.
	tip := nil.
	config := ''.
	centralError := nil.
	preflightError := nil.
	(repository exists or: [ repository isSymlink. ])
		ifTrue: [ [ aManager validateCentralFor: entry. ]
				on: Error
				do: [ :error | 
					preflightError := error messageText.
					centralError := preflightError. ].
			preflightError
				ifNil: [ [ registrations := aManager worktreesAt: repository entry: entry.
					config := aManager
							gitTextAt: repository
							args: #('config' '--local' '--list').
					tip := self
							targetImageTipIn: repository
							with: aManager
							workspace: workspace. ]
						on: Error
						do: [ :error | centralError := error messageText. ]. ]. ].
	owned
		ifTrue: [ head := aManager commitFor: 'HEAD' in: checkout.
			current := [ aManager
					gitTextAt: checkout
					args: #('symbolic-ref' '--quiet' 'HEAD'). ]
					on: GtGitCliCommandError
					do: [ :error | error exitCode = 1 ifTrue: [ ''. ] ifFalse: [ error pass. ]. ]. ].
	^ self
		copyScopeValue: {checkout fullName.
				(aManager normalizedDirectory: checkout) fullName.
				checkout exists.
				checkout isSymlink.
				owned.
				current.
				head.
				tip.
				repository fullName.
				repository exists.
				repository isSymlink.
				config.
				centralError.
				GtGitImageWorktreeBranchRemovalTarget new
					stateFor: (self reviewedRegistrations: registrations forCheckout: checkout)
					with: aManager.
				preflightError}.
]

{ #category : #accessing }
GtGitImageWorktreeAttachOperation >> targetImageTipIn: repository with: aManager workspace: workspace [
	^ aManager commitFor: 'refs/heads/' , workspace imageBranch in: repository.
]

{ #category : #accessing }
GtGitImageWorktreeAttachOperation >> targets [
	^ self copyScopeValue: targets.
]

{ #category : #accessing }
GtGitImageWorktreeAttachOperation >> transitionFor: entry state: state workspace: workspace [
	| current imageRef integration |
	(state at: 13) ifNotNil: [ :reason | ^ 'Unavailable: ' , reason. ].
	(state at: 5) ifFalse: [ ^ 'Skip: missing or foreign checkout'. ].
	current := state at: 6.
	imageRef := 'refs/heads/' , workspace imageBranch.
	integration := self integrationEffectFor: entry.
	current = imageRef ifTrue: [ ^ integration , '; skip already attached'. ].
	(current isNotEmpty
		and: [ current ~= ('refs/heads/' , entry bootstrapBranch)
				and: [ entry bootstrapAlias isEmpty
						or: [ current ~= ('refs/heads/' , entry bootstrapAlias). ]. ]. ])
		ifTrue: [ ^ 'Skip unrelated branch: ' , current. ].
	((state at: 14) anySatisfy: [ :registration | registration fourth = imageRef. ])
		ifTrue: [ ^ 'Will fail: image branch checked out elsewhere'. ].
	(state at: 7) ifNil: [ ^ 'Will fail: HEAD has no commit'. ].
	((state at: 8) notNil and: [ (state at: 8) ~= (state at: 7). ])
		ifTrue: [ ^ 'Will fail: image branch has a different commit'. ].
	^ (state at: 8)
		ifNil: [ 'Create image branch at HEAD; ' , integration , '; attach HEAD'. ]
		ifNotNil: [ integration , '; attach HEAD to existing image branch'. ].
]

{ #category : #accessing }
GtGitImageWorktreeAttachOperation >> transitionLabel [
	^ 'Attach'.
]

{ #category : #accessing }
GtGitImageWorktreeAttachOperation >> transitionOperation [
	^ #attach.
]

{ #category : #accessing }
GtGitImageWorktreeAttachOperation >> unavailableReason [
	^ reviewError.
]

{ #category : #accessing }
GtGitImageWorktreeAttachOperation >> validateReviewedEntries: entries with: targetManager [
	| workspace states |
	reviewError
		ifNotNil: [ self
				error: 'Refresh and review ' , self transitionLabel , ' targets: ' , reviewError. ].
	(self configurationWith: targetManager) = reviewedConfiguration
		ifFalse: [ self
				error: self transitionLabel , ' configuration changed; refresh and review targets.'. ].
	manifestPath asFileReference contents = reviewedContents
		ifFalse: [ self
				error: self transitionLabel , ' manifest changed; refresh and review targets.'. ].
	(self entrySignatures: entries) = reviewedEntries
		ifFalse: [ self
				error: self transitionLabel , ' parsed manifest changed; refresh and review targets.'. ].
	workspace := targetManager workspaceIn: imagePath.
	states := entries
			collect: [ :entry | 
				self
					stateFor: entry
					manager: targetManager
					workspace: workspace. ].
	states = reviewedState
		ifFalse: [ self
				error: self transitionLabel
						, ' checkout, registration or repository state changed; refresh and review targets.'. ].
]
