"
I represent a {{gtGitCommit:repository|commit=id}} annotation. I reuse the page-name grammar for the repository name and the commit argument ({{gtClass:LeCommitArgumentNode}}) for the commit id, which may be abbreviated; my resolution uses {{gtClass:GtGitRepository}}.
"
Class {
	#name : #LeGitCommitAnnotationNode,
	#superclass : #LePageAnnotationNode,
	#category : #'GToolkit4Git-Annotations'
}

{ #category : #'class initialization' }
LeGitCommitAnnotationNode class >> initialize [
	LeParser annotationParsers
		at: 'gtGitCommit'
		put: [ :parser | 
			| pageAnnotation commitAnnotation |
			pageAnnotation := parser
					spawnParser: LeAnnotationParser
					startingAt: LeAnnotationParser startingStateForPageAnnotation.
			commitAnnotation := self new.
			commitAnnotation separators: pageAnnotation separators.
			commitAnnotation items: pageAnnotation items.
			commitAnnotation ]
]

{ #category : #'class initialization' }
LeGitCommitAnnotationNode class >> obsolete [
	LeParser annotationParsers removeKey: 'gtGitCommit' ifAbsent: [  ].
	^ super obsolete
]

{ #category : #visiting }
LeGitCommitAnnotationNode >> acceptVisitor: anAnnotationParseVisitor [
	^ (anAnnotationParseVisitor respondsTo: #visitGitCommitAnnotation:)
		ifTrue: [ anAnnotationParseVisitor visitGitCommitAnnotation: self ]
		ifFalse: [ anAnnotationParseVisitor visitAnnotation: self ]
]

{ #category : #accessing }
LeGitCommitAnnotationNode >> commitId [
	^ self commitNode ifNotNil: [ :node | node value value ]
]

{ #category : #accessing }
LeGitCommitAnnotationNode >> commitNode [
	^ self items
		detect: [ :each | each isKindOf: LeCommitArgumentNode ]
		ifNone: [ nil ]
]

{ #category : #'context menu' }
LeGitCommitAnnotationNode >> contextMenuModelForHostElement: aHostElement [
	^ GtGitCommitAnnotationTarget
		menuItemsForObject: self imageObject
		hostElement: aHostElement
]

{ #category : #'context menu' }
LeGitCommitAnnotationNode >> hasContextMenuModel [
	^ self isDefined
]

{ #category : #accessing }
LeGitCommitAnnotationNode >> imageObject [
	^ self commitId
		ifNotNil: [ :anId | 
			self repository
				ifNotNil: [ :aRepository | 
					[ aRepository icebergRepository lookupCommit: anId ifAbsent: [ nil ] ]
						on: Error
						do: [ :anError | nil ] ] ]
]

{ #category : #testing }
LeGitCommitAnnotationNode >> isDefined [
	^ self imageObject notNil
]

{ #category : #accessing }
LeGitCommitAnnotationNode >> repository [
	^ self repositoryName
		ifNotNil: [ :aName | 
			(GtGitRepository hasRepoNamed: aName)
				ifTrue: [ GtGitRepository forRepoNamed: aName ] ]
]

{ #category : #accessing }
LeGitCommitAnnotationNode >> repositoryName [
	^ self nameNode ifNotNil: [ :node | node value source ]
]
