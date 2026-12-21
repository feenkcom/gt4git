"
I show how {{gtClass:LeGitAnnotationStyler}} styles git repository and git commit annotations in text snippets.
"
Class {
	#name : #LeGitAnnotationStylerExamples,
	#superclass : #Object,
	#category : #'GToolkit4Git-Lepiter-Examples'
}

{ #category : #support }
LeGitAnnotationStylerExamples >> foregroundOf: aText [
	^ ((aText attributesAt: 1)
		detect: [ :each | each class = BlTextForegroundAttribute ]
		ifNone: [ self assert: false description: 'Missing foreground attribute' ])
		paint blocResolveColorForTheme: BrGlamorousLightTheme new
]

{ #category : #support }
LeGitAnnotationStylerExamples >> hasButton: aText [
	^ (aText attributesAt: 1)
		anySatisfy: [ :each | each class = GtButtonAttribute ]
]

{ #category : #examples }
LeGitAnnotationStylerExamples >> registrationIsIdempotent [
	<gtExample>
	<return: #OrderedCollection>
	| stylers stylersBefore |
	stylers := LeSnippetStylerVisitor additionalStylers.
	stylersBefore := stylers copy.
	[ LeGitAnnotationStyler
		initialize;
		initialize.
	self assert: (stylers occurrencesOf: LeGitAnnotationStyler) equals: 1 ]
		ensure: [ stylers
				removeAll;
				addAll: stylersBefore ].
	^ stylers
]

{ #category : #examples }
LeGitAnnotationStylerExamples >> styleCommitAnnotation [
	<gtExample>
	<return: #GtExampleResultWithResources>
	| examples |
	examples := GtGitCommitAnnotationExamples new.
	^ examples
		withExampleCommitDo: [ :commit | 
			| text aTheme |
			text := self textOf: (examples linkStringForCommitId: commit shortId).
			aTheme := BrGlamorousLightTheme new.
			self
				assert: (self foregroundOf: text)
				equals: (aTheme markup foreground blocResolveColorForTheme: aTheme).
			self assert: (self hasButton: text).
			text ]
]

{ #category : #examples }
LeGitAnnotationStylerExamples >> styleMissingCommitAnnotation [
	<gtExample>
	<return: #GtExampleResultWithResources>
	| examples |
	examples := GtGitCommitAnnotationExamples new.
	^ examples
		withExampleCommitDo: [ :commit | 
			| text aTheme |
			text := self textOf: (examples linkStringForCommitId: 'deadbeef').
			aTheme := BrGlamorousLightTheme new.
			self
				assert: (self foregroundOf: text)
				equals: (aTheme link errorColor blocResolveColorForTheme: aTheme).
			self assert: (self hasButton: text) not.
			text ]
]

{ #category : #examples }
LeGitAnnotationStylerExamples >> styleMissingRepositoryAnnotation [
	<gtExample>
	<return: #BlText>
	| text aTheme |
	text := self
			textOf: '{{gtGitRepository:gt4git-missing-' , UUID new asString36 , '}}'.
	aTheme := BrGlamorousLightTheme new.
	self
		assert: (self foregroundOf: text)
		equals: (aTheme link errorColor blocResolveColorForTheme: aTheme).
	self assert: (self hasButton: text) not.
	^ text
]

{ #category : #examples }
LeGitAnnotationStylerExamples >> styleRepositoryAnnotation [
	<gtExample>
	<return: #BlText>
	| examples |
	examples := GtGitRepositoryAnnotationExamples new.
	^ examples
		withExampleRepositoryDo: [ | text aTheme |
			text := self textOf: examples exampleLinkString.
			aTheme := BrGlamorousLightTheme new.
			self
				assert: (self foregroundOf: text)
				equals: (aTheme markup foreground blocResolveColorForTheme: aTheme).
			self assert: (self hasButton: text).
			text ]
]

{ #category : #support }
LeGitAnnotationStylerExamples >> textOf: aString [
	| text anAst snippet styler |
	anAst := LeParser parse: aString.
	snippet := LeTextSnippet new string: aString.
	text := snippet text.
	styler := LeSnippetStyler new snippetViewModel: snippet asSnippetViewModel.
	styler style: text ast: anAst.
	^ text
]
