Extension { #name : #GitCliCommitStore }

{ #category : #'*GToolkit4Git' }
GitCliCommitStore >> gtCommit [
	^ commit
]

{ #category : #'*GToolkit4Git' }
GitCliCommitStore >> gtExternalProcess [
	^ gitFileReader ifNotNil: [ :aReader | aReader gtExternalProcess ]
]
