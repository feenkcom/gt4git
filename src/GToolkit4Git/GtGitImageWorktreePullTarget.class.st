Class {
	#name : #GtGitImageWorktreePullTarget,
	#superclass : #Object,
	#instVars : [
		'registration',
		'selected',
		'integrationRef',
		'unavailableReason',
		'originUrl'
	],
	#category : #'GToolkit4Git-Model'
}

{ #category : #accessing }
GtGitImageWorktreePullTarget >> integrationRef [
	^ integrationRef.
]

{ #category : #accessing }
GtGitImageWorktreePullTarget >> integrationRef: anObject [
	integrationRef := anObject.
]

{ #category : #'pull operations' }
GtGitImageWorktreePullTarget >> isReady [
	^ unavailableReason isNil and: [ integrationRef notNil. ].
]

{ #category : #accessing }
GtGitImageWorktreePullTarget >> originUrl [
	^ originUrl.
]

{ #category : #accessing }
GtGitImageWorktreePullTarget >> originUrl: aString [
	originUrl := aString.
]

{ #category : #'pull operations' }
GtGitImageWorktreePullTarget >> prepareWith: aManager [
	^ self prepareWith: aManager registrations: aManager registrations.
]

{ #category : #'pull operations' }
GtGitImageWorktreePullTarget >> prepareWith: aManager registrations: registrations [
	integrationRef := nil.
	originUrl := nil.
	unavailableReason := nil.
	[ aManager validatePullRegistration: registration registrations: registrations.
	originUrl := aManager
			gitTextAt: registration checkoutDirectory
			args: #('remote' 'get-url' 'origin').
	integrationRef := aManager pullIntegrationRefFor: registration. ]
		on: Error
		do: [ :error | unavailableReason := error messageText. ].
	^ self.
]

{ #category : #accessing }
GtGitImageWorktreePullTarget >> registration [
	^ registration.
]

{ #category : #accessing }
GtGitImageWorktreePullTarget >> registration: anObject [
	registration := anObject.
]

{ #category : #accessing }
GtGitImageWorktreePullTarget >> selected [
	^ selected.
]

{ #category : #accessing }
GtGitImageWorktreePullTarget >> selected: anObject [
	selected := anObject.
]

{ #category : #accessing }
GtGitImageWorktreePullTarget >> unavailableReason [
	^ unavailableReason.
]

{ #category : #accessing }
GtGitImageWorktreePullTarget >> unavailableReason: anObject [
	unavailableReason := anObject.
]
