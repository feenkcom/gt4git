Class {
	#name : #LeGitAnnotationNode,
	#superclass : #LeGitParseNode,
	#instVars : [
		'repository',
		'bars',
		'arguments'
	],
	#category : #'GToolkit4Git-Lepiter'
}

{ #category : #generated }
LeGitAnnotationNode >> acceptVisitor: aGitParseVisitor [
	^ aGitParseVisitor visitGitAnnotation: self
]

{ #category : #generated }
LeGitAnnotationNode >> arguments [
	^ arguments
]

{ #category : #generated }
LeGitAnnotationNode >> arguments: anOrderedCollection [
	self setParents: self arguments to: nil.
	arguments := anOrderedCollection.
	self setParents: self arguments to: self
]

{ #category : #generated }
LeGitAnnotationNode >> bars [
	^ bars
]

{ #category : #generated }
LeGitAnnotationNode >> bars: anOrderedCollection [
	bars := anOrderedCollection
]

{ #category : #generated }
LeGitAnnotationNode >> compositeNodeVariables [
	^ #(#arguments)
]

{ #category : #generated }
LeGitAnnotationNode >> compositeTokenVariables [
	^ #(#bars)
]

{ #category : #accessing }
LeGitAnnotationNode >> defaultExportLabel [
	^ self subclassResponsibility
]

{ #category : #accessing }
LeGitAnnotationNode >> exportLabel [
	^ self hasLabel ifTrue: [ self label ] ifFalse: [ self defaultExportLabel ]
]

{ #category : #accessing }
LeGitAnnotationNode >> gitRepository [
	^ self repositoryName
		ifNotNil: [ :aName | 
			(GtGitRepository hasRepoNamed: aName)
				ifTrue: [ GtGitRepository forRepoNamed: aName ] ]
]

{ #category : #testing }
LeGitAnnotationNode >> hasContextMenuModel [
	^ self isDefined
]

{ #category : #accessing }
LeGitAnnotationNode >> hasLabel [
	^ self labelNode notNil
]

{ #category : #accessing }
LeGitAnnotationNode >> imageObject [
	^ self subclassResponsibility
]

{ #category : #'generated-initialize-release' }
LeGitAnnotationNode >> initialize [
	super initialize.
	bars := OrderedCollection new: 2.
	arguments := OrderedCollection new: 2.
]

{ #category : #testing }
LeGitAnnotationNode >> isDefined [
	^ self imageObject notNil
]

{ #category : #accessing }
LeGitAnnotationNode >> label [
	^ self labelNode ifNotNil: [ :aNode | aNode label ]
]

{ #category : #accessing }
LeGitAnnotationNode >> labelNode [
	^ self arguments
		detect: [ :each | each isKindOf: LeGitLabelArgumentNode ]
		ifNone: [ nil ]
]

{ #category : #generated }
LeGitAnnotationNode >> nodeVariables [
	^ #(#repository)
]

{ #category : #generated }
LeGitAnnotationNode >> repository [
	^ repository
]

{ #category : #generated }
LeGitAnnotationNode >> repository: aLeGitRepositoryNameNode [
	self repository notNil ifTrue: [ self repository parent: nil ].
	repository := aLeGitRepositoryNameNode.
	self repository notNil ifTrue: [ self repository parent: self ]
]

{ #category : #accessing }
LeGitAnnotationNode >> repositoryName [
	^ repository ifNotNil: [ :aNode | aNode value source ]
]
