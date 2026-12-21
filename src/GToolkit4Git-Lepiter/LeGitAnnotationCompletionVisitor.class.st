"
I complete the repository names, the argument names and the commit ids of {{gtClass:LeGitRepositoryAnnotationNode}} and {{gtClass:LeGitCommitAnnotationNode}} while the user types. I am registered in `LeContentCompletionVisitor additionalCompletionVisitors`.
"
Class {
	#name : #LeGitAnnotationCompletionVisitor,
	#superclass : #Object,
	#traits : 'TSmaCCComponentVisitor + (TLeGitParseNodeVisitor - {#acceptNode:})',
	#classTraits : 'TSmaCCComponentVisitor classTrait + TLeGitParseNodeVisitor classTrait',
	#category : #'GToolkit4Git-Lepiter'
}

{ #category : #initialization }
LeGitAnnotationCompletionVisitor class >> initialize [
	LeContentCompletionVisitor additionalCompletionVisitors addIfNotPresent: self
]

{ #category : #initialization }
LeGitAnnotationCompletionVisitor class >> obsolete [
	LeContentCompletionVisitor additionalCompletionVisitors
		remove: self
		ifAbsent: [  ].
	^ super obsolete
]

{ #category : #private }
LeGitAnnotationCompletionVisitor >> addStreamFor: candidates startingWith: aPrefix [
	^ self composite
		addStream: ((candidates asyncStreamStartingWith: aPrefix)
				collect: [ :each | 
					GtInsertTextCompletionAction
						labeled: (self composite strategy labelFor: each withSearch: aPrefix)
						completion: (each allButFirst: aPrefix size)
						position: self position ])
]

{ #category : #private }
LeGitAnnotationCompletionVisitor >> argumentNamesFor: anAnnotation [
	| names |
	names := GtPrefixTree new.
	(anAnnotation respondsTo: #commitNode)
		ifTrue: [ anAnnotation commitNode ifNil: [ names add: 'commit=' ] ].
	anAnnotation labelNode ifNil: [ names add: 'label=' ].
	^ names
]

{ #category : #private }
LeGitAnnotationCompletionVisitor >> isPosition: aPosition insideToken: aToken [
	^ aPosition >= aToken startPosition
		and: [ aPosition <= (aToken stopPosition + 1) ]
]

{ #category : #accessing }
LeGitAnnotationCompletionVisitor >> position [
	^ self composite position
]

{ #category : #private }
LeGitAnnotationCompletionVisitor >> prefixFor: aToken [
	| start stop |
	start := aToken startPosition.
	stop := self position min: aToken stopPosition.
	stop < start ifTrue: [ ^ '' ].
	^ self text asString copyFrom: start to: stop
]

{ #category : #private }
LeGitAnnotationCompletionVisitor >> repositoryNames [
	| names |
	names := GtPrefixTree new.
	IceRepository registry do: [ :each | names add: each name asString ].
	^ names
]

{ #category : #accessing }
LeGitAnnotationCompletionVisitor >> text [
	^ self composite text
]

{ #category : #visiting }
LeGitAnnotationCompletionVisitor >> visitGitAnnotation: anAnnotation [
	| names |
	(anAnnotation bars notEmpty
		and: [ anAnnotation bars last stopPosition = self position ])
		ifTrue: [ names := self argumentNamesFor: anAnnotation.
			names isEmpty ifFalse: [ ^ self addStreamFor: names startingWith: '' ] ].
	^ self visitGitParse: anAnnotation
]

{ #category : #visiting }
LeGitAnnotationCompletionVisitor >> visitGitCommitAnnotation: anAnnotation [
	^ self visitGitAnnotation: anAnnotation
]

{ #category : #visiting }
LeGitAnnotationCompletionVisitor >> visitGitRepositoryAnnotation: anAnnotation [
	^ self visitGitAnnotation: anAnnotation
]

{ #category : #visiting }
LeGitAnnotationCompletionVisitor >> visitGitRepositoryName: aName [
	| aToken |
	aToken := aName value.
	(aToken notNil and: [ self isPosition: self position insideToken: aToken ])
		ifTrue: [ ^ self
				addStreamFor: self repositoryNames
				startingWith: (self prefixFor: aToken) ].
	^ self visitGitParse: aName
]
