"
I retain an independent checkout-registration snapshot and its removal selection. My read-only preparation explains unsupported targets. Execution revalidates canonical path, owning cache and fresh exact registration identity.
"
Class {
	#name : #GtGitImageWorktreeRemovalTarget,
	#superclass : #Object,
	#instVars : [
		'registration',
		'selected',
		'unavailableReason'
	],
	#category : #'GToolkit4Git-Model'
}

{ #category : #private }
GtGitImageWorktreeRemovalTarget >> copyForExecution [
	^ self shallowCopy
		registration: registration;
		yourself.
]

{ #category : #accessing }
GtGitImageWorktreeRemovalTarget >> identity [
	^ {registration repositoryPath.
		registration centralDirectory fullName.
		registration checkoutDirectory fullName.
		registration branch.
		registration head}.
]

{ #category : #accessing }
GtGitImageWorktreeRemovalTarget >> isReady [
	^ unavailableReason isNil.
]

{ #category : #accessing }
GtGitImageWorktreeRemovalTarget >> prepareWith: aManager image: image [
	unavailableReason := [ self validateWith: aManager image: image.
		nil. ] on: Error do: [ :error | error messageText. ].
	selected := self isReady.
	^ self.
]

{ #category : #accessing }
GtGitImageWorktreeRemovalTarget >> registration [
	^ registration.
]

{ #category : #accessing }
GtGitImageWorktreeRemovalTarget >> registration: anObject [
	registration := anObject shallowCopy
			repositoryPath: anObject repositoryPath copy;
			checkoutDirectory: anObject checkoutDirectory fullName asFileReference;
			centralDirectory: anObject centralDirectory fullName asFileReference;
			head: anObject head copy;
			branch: anObject branch copy;
			yourself.
]

{ #category : #accessing }
GtGitImageWorktreeRemovalTarget >> selected [
	^ selected.
]

{ #category : #accessing }
GtGitImageWorktreeRemovalTarget >> selected: aBoolean [
	selected := aBoolean.
]

{ #category : #accessing }
GtGitImageWorktreeRemovalTarget >> unavailableReason [
	^ unavailableReason.
]

{ #category : #validation }
GtGitImageWorktreeRemovalTarget >> validateWith: aManager image: image [
	| reason matches current |
	(aManager normalizedDirectory: registration checkoutDirectory)
		= (aManager
				normalizedDirectory: image asFileReference / 'gitreps' / registration repositoryPath)
		ifFalse: [ self
				error: 'Removal is unavailable for relocated checkouts; select the canonical repository checkout.'. ].
	(aManager normalizedDirectory: registration centralDirectory)
		= (aManager
				normalizedDirectory: aManager cacheDirectory / registration repositoryPath)
		ifFalse: [ self error: 'Removal cache does not own the selected checkout.'. ].
	reason := registration operationUnavailableReasonFor: #removeImage.
	reason ifNotNil: [ self error: reason. ].
	matches := aManager registrations
			select: [ :each | 
				(aManager normalizedDirectory: each checkoutDirectory)
					= (aManager normalizedDirectory: registration checkoutDirectory). ].
	matches size = 1
		ifFalse: [ self error: 'Checkout registration is missing or ambiguous; reopen removal.'. ].
	current := matches first.
	(current repositoryPath = registration repositoryPath
		and: [ current centralDirectory = registration centralDirectory
				and: [ current branch = registration branch
						and: [ current head = registration head. ]. ]. ])
		ifFalse: [ self error: 'Checkout registration changed; reopen removal.'. ].
	reason := current operationUnavailableReasonFor: #removeImage.
	reason ifNotNil: [ self error: reason. ].
	^ current.
]
