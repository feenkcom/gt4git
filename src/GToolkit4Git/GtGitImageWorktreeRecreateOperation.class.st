"
I confirm recreation of one exact registered checkout. I inherit configuration, native jobs and retained results, while freezing target identity and revalidating it under the backend cache lock. Force defaults to false. Recreation preserves the retained image branch tip.
"
Class {
	#name : #GtGitImageWorktreeRecreateOperation,
	#superclass : #GtGitImageWorktreeOperation,
	#category : #'GToolkit4Git-Model'
}

{ #category : #accessing }
GtGitImageWorktreeRecreateOperation >> checkoutPath [
	^ sourceContext checkoutDirectory fullName.
]

{ #category : #magritte }
GtGitImageWorktreeRecreateOperation >> checkoutPathDescription [
	<magritteDescription>
	^ MAStringDescription new
		accessor: #checkoutPath;
		label: 'Exact checkout';
		priority: 5;
		beReadOnly;
		yourself.
]

{ #category : #private }
GtGitImageWorktreeRecreateOperation >> copyForExecution [
	| copy |
	copy := super copyForExecution.
	copy sourceContext: sourceContext.
	^ copy.
]

{ #category : #execution }
GtGitImageWorktreeRecreateOperation >> dispatch [
	| targetManager |
	targetManager := self configuredManager.
	self validateTargetIdentityWith: targetManager.
	^ targetManager
		withCacheLockDo: [ self validateTargetWith: targetManager.
			targetManager
				recreate: repositoryPath
				in: imagePath
				manifest: manifestPath
				force: force. ].
]

{ #category : #magritte }
GtGitImageWorktreeRecreateOperation >> forceDescription [
	<magritteDescription>
	^ super forceDescription
		label: 'Force (discard uncommitted changes)';
		yourself.
]

{ #category : #'gt-views' }
GtGitImageWorktreeRecreateOperation >> gtMagritteFor: aView [
	<gtView>
	^ (super gtMagritteFor: aView)
		question: 'Which exact checkout and force setting are confirmed before Recreate checkout is pressed?'.
]

{ #category : #magritte }
GtGitImageWorktreeRecreateOperation >> imagePathDescription [
	<magritteDescription>
	^ super imagePathDescription
		beReadOnly;
		yourself.
]

{ #category : #magritte }
GtGitImageWorktreeRecreateOperation >> magritteAcceptAction [
	<magritteActionDescription>
	^ super magritteAcceptAction
		label: 'Recreate checkout';
		yourself.
]

{ #category : #accessing }
GtGitImageWorktreeRecreateOperation >> recreateScope [
	^ 'Retain the image branch tip; use the manifest only if that branch is absent.'.
]

{ #category : #magritte }
GtGitImageWorktreeRecreateOperation >> recreateScopeDescription [
	<magritteDescription>
	^ MAStringDescription new
		accessor: #recreateScope;
		label: 'Scope';
		priority: 6;
		beReadOnly;
		yourself.
]

{ #category : #magritte }
GtGitImageWorktreeRecreateOperation >> repositoryPathDescription [
	<magritteDescription>
	^ super repositoryPathDescription
		beReadOnly;
		yourself.
]

{ #category : #accessing }
GtGitImageWorktreeRecreateOperation >> sourceContext: aRegistration [
	(aRegistration isKindOf: GtGitImageRegisteredWorktree)
		ifFalse: [ self error: 'Recreate requires an exact checkout registration.'. ].
	super
		sourceContext: (aRegistration shallowCopy
				repositoryPath: aRegistration repositoryPath copy;
				centralDirectory: aRegistration centralDirectory fullName asFileReference;
				checkoutDirectory: aRegistration checkoutDirectory fullName asFileReference;
				head: (aRegistration head ifNotNil: [ :value | value copy. ]);
				branch: (aRegistration branch ifNotNil: [ :value | value copy. ]);
				attributes: aRegistration attributes copy;
				yourself).
]

{ #category : #accessing }
GtGitImageWorktreeRecreateOperation >> unavailableReason [
	^ [ self validateTargetWith: self configuredManager.
	nil. ] on: Error do: [ :error | error messageText. ].
]

{ #category : #private }
GtGitImageWorktreeRecreateOperation >> validateTargetIdentityWith: targetManager [
	| expectedImage reason |
	(sourceContext isKindOf: GtGitImageRegisteredWorktree)
		ifFalse: [ self error: 'Recreate requires an exact checkout registration.'. ].
	expectedImage := sourceContext workspaceDirectory
			ifNil: [ self error: 'Checkout is outside the recognized image layout.'. ].
	reason := sourceContext operationUnavailableReasonFor: #recreate.
	reason ifNotNil: [ self error: reason. ].
	(repositoryPath = sourceContext repositoryPath
		and: [ (targetManager normalizedDirectory: imagePath)
				= (targetManager normalizedDirectory: expectedImage parent). ])
		ifFalse: [ self error: 'Recreate target changed; reopen the checkout request.'. ].
	(targetManager
		normalizedDirectory: targetManager cacheDirectory / repositoryPath)
		= (targetManager normalizedDirectory: sourceContext centralDirectory)
		ifFalse: [ self error: 'Recreate cache does not own the selected checkout.'. ].
	^ self.
]

{ #category : #private }
GtGitImageWorktreeRecreateOperation >> validateTargetWith: targetManager [
	| matches current reason |
	self validateTargetIdentityWith: targetManager.
	matches := targetManager registrations
			select: [ :each | 
				(targetManager normalizedDirectory: each checkoutDirectory)
					= (targetManager normalizedDirectory: sourceContext checkoutDirectory). ].
	matches size = 1
		ifFalse: [ self
				error: 'Checkout registration is missing or ambiguous; resolve registrations before recreating.'. ].
	current := matches first.
	(current repositoryPath = sourceContext repositoryPath
		and: [ current centralDirectory = sourceContext centralDirectory
				and: [ current branch = sourceContext branch
						and: [ current head = sourceContext head. ]. ]. ])
		ifFalse: [ self error: 'Checkout registration changed; reopen the recreate request.'. ].
	reason := current operationUnavailableReasonFor: #recreate.
	reason ifNotNil: [ self error: reason. ].
	^ current.
]
