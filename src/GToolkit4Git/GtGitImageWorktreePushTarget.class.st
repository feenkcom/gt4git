"
I retain one exact checkout snapshot, effective fetch origin, single effective push origin and normalized push destination identity. My preparation reads local configuration and registrations only.
"
Class {
	#name : #GtGitImageWorktreePushTarget,
	#superclass : #GtGitImageWorktreePullTarget,
	#instVars : [
		'fetchOriginUrl',
		'originKey'
	],
	#category : #'GToolkit4Git-Model'
}

{ #category : #'integration operations' }
GtGitImageWorktreePushTarget >> destinationKey [
	^ {originKey.
		integrationRef}.
]

{ #category : #'integration operations' }
GtGitImageWorktreePushTarget >> expectedDestination [
	^ {originUrl.
		integrationRef.
		fetchOriginUrl.
		originKey.
		registration head}.
]

{ #category : #accessing }
GtGitImageWorktreePushTarget >> fetchOriginUrl [
	^ fetchOriginUrl.
]

{ #category : #accessing }
GtGitImageWorktreePushTarget >> fetchOriginUrl: aValue [
	fetchOriginUrl := aValue.
]

{ #category : #accessing }
GtGitImageWorktreePushTarget >> originKey [
	^ originKey.
]

{ #category : #accessing }
GtGitImageWorktreePushTarget >> originKey: aValue [
	originKey := aValue.
]

{ #category : #'integration operations' }
GtGitImageWorktreePushTarget >> prepareWith: aManager registrations: registrations [
	| model |
	integrationRef := nil.
	originUrl := nil.
	fetchOriginUrl := nil.
	originKey := nil.
	unavailableReason := nil.
	[ aManager validatePullRegistration: registration registrations: registrations.
	model := GtGitRepository
			fromIcebergRepository: (IceGitCliRepository on: registration checkoutDirectory).
	fetchOriginUrl := model effectiveFetchOrigin.
	originUrl := model effectivePushOrigin.
	originKey := model pushOriginKeyFor: originUrl.
	integrationRef := aManager pushIntegrationRefFor: registration. ]
		on: Error
		do: [ :error | unavailableReason := error messageText. ].
	^ self.
]
