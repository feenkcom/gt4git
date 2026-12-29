"
I show how the git repository and git commit annotations are parsed by {{gtClass:LeGitAnnotationParser}}.
"
Class {
	#name : #LeGitAnnotationParserExamples,
	#superclass : #Object,
	#category : #'GToolkit4Git-Lepiter-Examples'
}

{ #category : #examples }
LeGitAnnotationParserExamples >> annotationParsersAreRegistered [
	<gtExample>
	<return: #Array>
	| names |
	names := #('gtGitRepository' 'gtGitCommit').
	names
		do: [ :each | self assert: (LeParser annotationParsers includesKey: each) ].
	^ names
]

{ #category : #examples }
LeGitAnnotationParserExamples >> annotationWithTrailingBar [
	<gtExample>
	<return: #LeGitCommitAnnotationNode>
	| annotation |
	annotation := (self
			nodesIn: '{{gtGitCommit:gt4git|}}'
			of: LeGitCommitAnnotationNode) anyOne.
	self assert: annotation bars size equals: 1.
	self assert: annotation arguments isEmpty.
	^ annotation
]

{ #category : #examples }
LeGitAnnotationParserExamples >> commitAnnotation [
	<gtExample>
	<return: #LeGitCommitAnnotationNode>
	| annotation |
	annotation := (self
			nodesIn: '{{gtGitCommit:gt4git|commit=920da2b}}'
			of: LeGitCommitAnnotationNode) anyOne.
	self assert: annotation repositoryName equals: 'gt4git'.
	self assert: annotation commitId equals: '920da2b'.
	self assert: annotation hasLabel not.
	self assert: annotation exportLabel equals: 'gt4git@920da2b'.
	^ annotation
]

{ #category : #examples }
LeGitAnnotationParserExamples >> commitAnnotationWithLabel [
	<gtExample>
	<return: #LeGitCommitAnnotationNode>
	| annotation |
	annotation := (self
			nodesIn: '{{gtGitCommit:gt4git|commit=920da2b|label=The fix: cleanup}}'
			of: LeGitCommitAnnotationNode) anyOne.
	self assert: annotation commitId equals: '920da2b'.
	self assert: annotation label equals: 'The fix: cleanup'.
	self assert: annotation exportLabel equals: 'The fix: cleanup'.
	^ annotation
]

{ #category : #examples }
LeGitAnnotationParserExamples >> commitAnnotationWithLabelFirst [
	<gtExample>
	<return: #LeGitCommitAnnotationNode>
	| annotation |
	annotation := (self
			nodesIn: '{{gtGitCommit:gt4git | label=A fix | commit=920da2b }}'
			of: LeGitCommitAnnotationNode) anyOne.
	self assert: annotation commitId equals: '920da2b'.
	self assert: annotation label equals: 'A fix'.
	^ annotation
]

{ #category : #examples }
LeGitAnnotationParserExamples >> commitAnnotationWithoutCommit [
	<gtExample>
	<return: #LeGitCommitAnnotationNode>
	| annotation |
	annotation := (self
			nodesIn: '{{gtGitCommit:gt4git}}'
			of: LeGitCommitAnnotationNode) anyOne.
	self assert: annotation commitNode isNil.
	self assert: annotation commitId isNil.
	self assert: annotation isDefined not.
	self assert: annotation exportLabel equals: 'gt4git'.
	^ annotation
]

{ #category : #examples }
LeGitAnnotationParserExamples >> commitAnnotationWithoutValueIsNotParsed [
	<gtExample>
	<return: #OrderedCollection>
	| nodes |
	nodes := self gitAnnotationsIn: '{{gtGitCommit:gt4git|commit=}}'.
	self assert: nodes isEmpty.
	^ nodes
]

{ #category : #examples }
LeGitAnnotationParserExamples >> fullCommitAnnotation [
	<gtExample>
	<return: #LeGitCommitAnnotationNode>
	| annotation anId |
	anId := '920da2b0123456789abcdef0123456789abcdef0'.
	self assert: anId size equals: 40.
	annotation := (self
			nodesIn: '{{gtGitCommit:gt4git|commit=' , anId , '}}'
			of: LeGitCommitAnnotationNode) anyOne.
	self assert: annotation commitId equals: anId.
	^ annotation
]

{ #category : #support }
LeGitAnnotationParserExamples >> gitAnnotationsIn: aString [
	^ (self nodesIn: aString of: LeGitRepositoryAnnotationNode)
		, (self nodesIn: aString of: LeGitCommitAnnotationNode)
]

{ #category : #support }
LeGitAnnotationParserExamples >> nodesIn: aString of: aClass [
	^ ((LeParser parse: aString) // aClass) asOrderedCollection
]

{ #category : #examples }
LeGitAnnotationParserExamples >> repositoryAnnotation [
	<gtExample>
	<return: #LeGitRepositoryAnnotationNode>
	| annotation |
	annotation := (self
			nodesIn: '{{gtGitRepository:gt4git}}'
			of: LeGitRepositoryAnnotationNode) anyOne.
	self assert: annotation repositoryName equals: 'gt4git'.
	self assert: annotation hasLabel not.
	self assert: annotation exportLabel equals: 'gt4git'.
	^ annotation
]

{ #category : #examples }
LeGitAnnotationParserExamples >> repositoryAnnotationWithCommitIsNotParsed [
	<gtExample>
	<return: #OrderedCollection>
	| nodes |
	nodes := self gitAnnotationsIn: '{{gtGitRepository:gt4git|commit=920da2b}}'.
	self assert: nodes isEmpty.
	^ nodes
]

{ #category : #examples }
LeGitAnnotationParserExamples >> repositoryAnnotationWithLabel [
	<gtExample>
	<return: #LeGitRepositoryAnnotationNode>
	| annotation |
	annotation := (self
			nodesIn: '{{gtGitRepository:gt4git|label=Git tools}}'
			of: LeGitRepositoryAnnotationNode) anyOne.
	self assert: annotation repositoryName equals: 'gt4git'.
	self assert: annotation label equals: 'Git tools'.
	self assert: annotation exportLabel equals: 'Git tools'.
	^ annotation
]
