Class {
	#name : #GtGitImageWorktreeManifestEntry,
	#superclass : #Object,
	#instVars : [
		'repositoryPath',
		'originUrl',
		'buildRef',
		'bootstrapAlias'
	],
	#category : #'GToolkit4Git-Model'
}

{ #category : #accessing }
GtGitImageWorktreeManifestEntry >> bootstrapAlias [
	^ bootstrapAlias.
]

{ #category : #accessing }
GtGitImageWorktreeManifestEntry >> bootstrapAlias: anObject [
	bootstrapAlias := anObject.
]

{ #category : #accessing }
GtGitImageWorktreeManifestEntry >> bootstrapBranch [
	^ (buildRef beginsWith: 'refs/remotes/origin/')
		ifTrue: [ buildRef allButFirst: 'refs/remotes/origin/' size. ]
		ifFalse: [ buildRef allButFirst: 'refs/tags/' size. ].
]

{ #category : #accessing }
GtGitImageWorktreeManifestEntry >> buildRef [
	^ buildRef.
]

{ #category : #accessing }
GtGitImageWorktreeManifestEntry >> buildRef: anObject [
	buildRef := anObject.
]

{ #category : #views }
GtGitImageWorktreeManifestEntry >> gtBuildFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Build';
		priority: 5;
		question: 'Which remote, build ref and bootstrap alias are intended for this repository?';
		items: [ {{'Repository'.
					repositoryPath}.
				{'Origin'.
					originUrl}.
				{'Build ref'.
					buildRef}.
				{'Bootstrap alias'.
					bootstrapAlias}}. ];
		column: 'Property' text: #first;
		column: 'Value' text: #second.
]

{ #category : #accessing }
GtGitImageWorktreeManifestEntry >> originUrl [
	^ originUrl.
]

{ #category : #accessing }
GtGitImageWorktreeManifestEntry >> originUrl: anObject [
	originUrl := anObject.
]

{ #category : #accessing }
GtGitImageWorktreeManifestEntry >> repositoryPath [
	^ repositoryPath.
]

{ #category : #accessing }
GtGitImageWorktreeManifestEntry >> repositoryPath: anObject [
	repositoryPath := anObject.
]
