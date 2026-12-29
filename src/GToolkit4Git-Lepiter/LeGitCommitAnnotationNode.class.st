Class {
	#name : #LeGitCommitAnnotationNode,
	#superclass : #LeGitAnnotationNode,
	#category : #'GToolkit4Git-Lepiter'
}

{ #category : #generated }
LeGitCommitAnnotationNode >> acceptVisitor: aGitParseVisitor [
	^ aGitParseVisitor visitGitCommitAnnotation: self
]

{ #category : #accessing }
LeGitCommitAnnotationNode >> commitId [
	^ self commitNode ifNotNil: [ :aNode | aNode commitId ]
]

{ #category : #accessing }
LeGitCommitAnnotationNode >> commitNode [
	^ self arguments
		detect: [ :each | each isKindOf: LeGitCommitArgumentNode ]
		ifNone: [ nil ]
]

{ #category : #accessing }
LeGitCommitAnnotationNode >> contextMenuModelForHostElement: aHostElement [
	^ GtGitCommitAnnotationTarget
		menuItemsForObject: self imageObject
		hostElement: aHostElement
]

{ #category : #accessing }
LeGitCommitAnnotationNode >> defaultExportLabel [
	| aName aHash |
	aName := self repositoryName.
	aHash := self imageObject
			ifNil: [ self commitId ]
			ifNotNil: [ :aCommit | aCommit shortId ].
	aHash ifNil: [ ^ aName ifNil: [ '' ] ].
	^ aName ifNil: [ aHash ] ifNotNil: [ aName , '@' , aHash ]
]

{ #category : #accessing }
LeGitCommitAnnotationNode >> imageObject [
	^ self commitId
		ifNotNil: [ :anId | 
			self gitRepository
				ifNotNil: [ :aRepository | 
					[ aRepository icebergRepository lookupCommit: anId ifAbsent: [ nil ] ]
						on: Error
						do: [ :anError | nil ] ] ]
]
