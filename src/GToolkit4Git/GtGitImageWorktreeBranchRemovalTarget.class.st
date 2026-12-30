"
I capture one repository's complete registration scope for a branch: every matching path, its state, ownership and the shared branch tip. Selection applies to the whole repository scope because that is the existing branch-removal backend contract.
"
Class {
	#name : #GtGitImageWorktreeBranchRemovalTarget,
	#superclass : #Object,
	#instVars : [
		'repositoryPath',
		'centralDirectory',
		'registrations',
		'reviewedState',
		'reviewedTip',
		'selected',
		'unavailableReason'
	],
	#category : #'GToolkit4Git-Model'
}

{ #category : #accessing }
GtGitImageWorktreeBranchRemovalTarget >> centralDirectory [
	^ centralDirectory fullName asFileReference.
]

{ #category : #private }
GtGitImageWorktreeBranchRemovalTarget >> copyForExecution [
	^ self copy.
]

{ #category : #private }
GtGitImageWorktreeBranchRemovalTarget >> copyRegistration: aRegistration [
	^ aRegistration shallowCopy
		repositoryPath: aRegistration repositoryPath copy;
		centralDirectory: aRegistration centralDirectory fullName asFileReference;
		checkoutDirectory: aRegistration checkoutDirectory fullName asFileReference;
		head: aRegistration head copy;
		branch: aRegistration branch copy;
		attributes: (self copyScopeValue: aRegistration attributes);
		yourself.
]

{ #category : #private }
GtGitImageWorktreeBranchRemovalTarget >> copyScopeValue: anObject [
	(anObject isKindOf: FileReference)
		ifTrue: [ ^ anObject fullName asFileReference. ].
	anObject isString ifTrue: [ ^ anObject copy. ].
	(anObject isKindOf: Dictionary)
		ifTrue: [ | copy |
			copy := anObject class new.
			anObject
				keysAndValuesDo: [ :key :value | copy at: (self copyScopeValue: key) put: (self copyScopeValue: value). ].
			^ copy. ].
	(anObject isKindOf: SequenceableCollection)
		ifTrue: [ ^ anObject asArray collect: [ :each | self copyScopeValue: each. ]. ].
	^ anObject copy.
]

{ #category : #accessing }
GtGitImageWorktreeBranchRemovalTarget >> identity [
	^ self
		copyScopeValue: {repositoryPath.
				centralDirectory fullName.
				reviewedState.
				reviewedTip}.
]

{ #category : #accessing }
GtGitImageWorktreeBranchRemovalTarget >> initializeFrom: aRegistration manager: aManager branch: aBranch [
	repositoryPath := aRegistration repositoryPath copy.
	centralDirectory := aRegistration centralDirectory fullName asFileReference.
	registrations := self registrationsWith: aManager branch: aBranch.
	reviewedState := self stateFor: registrations with: aManager.
	reviewedTip := (aManager
			commitFor: 'refs/heads/' , aBranch
			in: centralDirectory) copy.
	unavailableReason := [ self validateWith: aManager branch: aBranch.
		nil. ] on: Error do: [ :error | error messageText. ].
	selected := self isReady.
	^ self.
]

{ #category : #accessing }
GtGitImageWorktreeBranchRemovalTarget >> isReady [
	^ unavailableReason isNil.
]

{ #category : #accessing }
GtGitImageWorktreeBranchRemovalTarget >> pathRows [
	^ reviewedState
		withIndexCollect: [ :state :index | 
			{self.
				self copyScopeValue: state.
				index = 1}. ].
]

{ #category : #accessing }
GtGitImageWorktreeBranchRemovalTarget >> pathsText [
	^ String lf
		join: (reviewedState
				collect: [ :each | each first , (each fifth ifTrue: [ ' (exists)'. ] ifFalse: [ ' (missing)'. ]). ]).
]

{ #category : #copying }
GtGitImageWorktreeBranchRemovalTarget >> postCopy [
	super postCopy.
	repositoryPath := repositoryPath copy.
	centralDirectory := centralDirectory fullName asFileReference.
	registrations := registrations
			collect: [ :each | self copyRegistration: each. ].
	reviewedState := self copyScopeValue: reviewedState.
	reviewedTip := reviewedTip copy.
	unavailableReason := unavailableReason copy.
]

{ #category : #accessing }
GtGitImageWorktreeBranchRemovalTarget >> registrations [
	^ registrations collect: [ :each | self copyRegistration: each. ].
]

{ #category : #private }
GtGitImageWorktreeBranchRemovalTarget >> registrationsWith: aManager branch: aBranch [
	^ ((aManager registrationsForSelection: repositoryPath -> centralDirectory)
		select: [ :each | each branch = ('refs/heads/' , aBranch). ])
		sorted: [ :a :b | a checkoutDirectory fullName < b checkoutDirectory fullName. ].
]

{ #category : #accessing }
GtGitImageWorktreeBranchRemovalTarget >> repositoryPath [
	^ repositoryPath copy.
]

{ #category : #accessing }
GtGitImageWorktreeBranchRemovalTarget >> reviewedTip [
	^ reviewedTip copy.
]

{ #category : #accessing }
GtGitImageWorktreeBranchRemovalTarget >> selected [
	^ selected.
]

{ #category : #accessing }
GtGitImageWorktreeBranchRemovalTarget >> selected: aBoolean [
	selected := aBoolean.
]

{ #category : #private }
GtGitImageWorktreeBranchRemovalTarget >> stateFor: aCollection with: aManager [
	^ aCollection
		collect: [ :each | 
			{each checkoutDirectory fullName copy.
				(aManager normalizedDirectory: each checkoutDirectory) fullName copy.
				each head copy.
				each branch copy.
				each checkoutDirectory exists.
				each checkoutDirectory isSymlink.
				each isOwnedCheckout.
				each attributes copy}. ].
]

{ #category : #accessing }
GtGitImageWorktreeBranchRemovalTarget >> unavailableReason [
	^ unavailableReason.
]

{ #category : #validation }
GtGitImageWorktreeBranchRemovalTarget >> validateWith: aManager branch: aBranch [
	| current |
	(aManager normalizedDirectory: aManager cacheDirectory / repositoryPath)
		= (aManager normalizedDirectory: centralDirectory)
		ifFalse: [ self error: 'Branch removal cache changed; reopen the request.'. ].
	current := self registrationsWith: aManager branch: aBranch.
	(self stateFor: current with: aManager) = reviewedState
		ifFalse: [ self
				error: 'Branch removal registrations or checkout state changed; reopen the request.'. ].
	(aManager commitFor: 'refs/heads/' , aBranch in: centralDirectory)
		= reviewedTip
		ifFalse: [ self error: 'Branch tip changed; reopen the removal request.'. ].
	current
		ifEmpty: [ self error: 'No reviewed branch registrations remain; reopen the request.'. ].
	current
		do: [ :each | 
			aManager
				validateRemovalOf: each
				force: true
				allowMissing: true. ].
	^ current.
]
