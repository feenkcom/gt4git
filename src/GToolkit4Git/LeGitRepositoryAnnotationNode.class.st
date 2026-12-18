"
I represent a {{gtGitRepository:...}} annotation. I reuse the page-name grammar so registered repository names can contain lowercase letters, digits, and punctuation; my resolution uses {{gtClass:GtGitRepository}}.
"
Class {
	#name : #LeGitRepositoryAnnotationNode,
	#superclass : #LePageAnnotationNode,
	#category : #'GToolkit4Git-Annotations'
}

{ #category : #'class initialization' }
LeGitRepositoryAnnotationNode class >> initialize [
	LeParser annotationParsers
		at: 'gtGitRepository'
		put: [ :parser | 
			| pageAnnotation repositoryAnnotation |
			pageAnnotation := parser
					spawnParser: LeAnnotationParser
					startingAt: LeAnnotationParser startingStateForPageAnnotation.
			repositoryAnnotation := self new.
			repositoryAnnotation separators: pageAnnotation separators.
			repositoryAnnotation items: pageAnnotation items.
			repositoryAnnotation ]
]

{ #category : #'class initialization' }
LeGitRepositoryAnnotationNode class >> obsolete [
	LeParser annotationParsers removeKey: 'gtGitRepository' ifAbsent: [  ].
	^ super obsolete
]

{ #category : #visiting }
LeGitRepositoryAnnotationNode >> acceptVisitor: anAnnotationParseVisitor [
	^ (anAnnotationParseVisitor respondsTo: #visitGitRepositoryAnnotation:)
		ifTrue: [ anAnnotationParseVisitor visitGitRepositoryAnnotation: self ]
		ifFalse: [ anAnnotationParseVisitor visitAnnotation: self ]
]

{ #category : #'context menu' }
LeGitRepositoryAnnotationNode >> contextMenuModelForHostElement: aHostElement [
	^ GtGitRepositoryAnnotationTarget
		menuItemsForObject: self imageObject
		hostElement: aHostElement
]

{ #category : #'context menu' }
LeGitRepositoryAnnotationNode >> hasContextMenuModel [
	^ self isDefined
]

{ #category : #accessing }
LeGitRepositoryAnnotationNode >> imageObject [
	^ self repositoryName
		ifNotNil: [ :aName | 
			(GtGitRepository hasRepoNamed: aName)
				ifTrue: [ GtGitRepository forRepoNamed: aName ] ]
]

{ #category : #testing }
LeGitRepositoryAnnotationNode >> isDefined [
	^ self imageObject notNil
]

{ #category : #accessing }
LeGitRepositoryAnnotationNode >> repositoryName [
	^ self nameNode ifNotNil: [ :node | node value source ]
]
