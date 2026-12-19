"
I show how {{gtClass:LeGitAnnotationCompletionVisitor}} completes git repository and git commit annotations.
"
Class {
	#name : #LeGitAnnotationCompletionVisitorExamples,
	#superclass : #Object,
	#category : #'GToolkit4Git-Lepiter-Examples'
}

{ #category : #examples }
LeGitAnnotationCompletionVisitorExamples >> completeCommitArgumentNames [
	<gtExample>
	<return: #OrderedCollection>
	| aString actions |
	aString := '{{gtGitCommit:gt4git|}}'.
	actions := self completionActionsIn: aString at: (aString indexOf: $}) - 1.
	self assert: (actions collect: #text) asSet equals: #('commit=' 'label=') asSet.
	^ actions
]

{ #category : #examples }
LeGitAnnotationCompletionVisitorExamples >> completeOnlyMissingArgumentNames [
	<gtExample>
	<return: #OrderedCollection>
	| aString actions |
	aString := '{{gtGitCommit:gt4git|commit=920da2b|}}'.
	actions := self completionActionsIn: aString at: (aString indexOf: $}) - 1.
	self assert: (actions collect: #text) asSet equals: #('label=') asSet.
	^ actions
]

{ #category : #examples }
LeGitAnnotationCompletionVisitorExamples >> completeRepositoryArgumentNames [
	<gtExample>
	<return: #OrderedCollection>
	| aString actions |
	aString := '{{gtGitRepository:gt4git|}}'.
	actions := self completionActionsIn: aString at: (aString indexOf: $}) - 1.
	self assert: (actions collect: #text) asSet equals: #('label=') asSet.
	^ actions
]

{ #category : #examples }
LeGitAnnotationCompletionVisitorExamples >> completeRepositoryName [
	<gtExample>
	<return: #OrderedCollection>
	| examples |
	examples := GtGitRepositoryAnnotationExamples new.
	^ examples
		withExampleRepositoryDo: [ | aString actions |
			aString := '{{gtGitRepository:'
					, (examples exampleRepositoryName copyFrom: 1 to: 8) , '}}'.
			actions := self completionActionsIn: aString at: (aString indexOf: $}) - 1.
			self
				assert: ((actions collect: #text) asArray
						includes: (examples exampleRepositoryName allButFirst: 8)).
			actions ]
]

{ #category : #support }
LeGitAnnotationCompletionVisitorExamples >> completionActionsIn: aString at: aPosition [
	| aResult actions |
	aResult := LeCompletionStrategy new
			completionResultFor: aString
			at: aPosition
			requested: true.
	actions := OrderedCollection new.
	aResult completionActionsWithIndexDo: [ :each :index | actions add: each ].
	^ actions
]

{ #category : #examples }
LeGitAnnotationCompletionVisitorExamples >> registrationIsIdempotent [
	<gtExample>
	<return: #OrderedCollection>
	| visitors visitorsBefore |
	visitors := LeContentCompletionVisitor additionalCompletionVisitors.
	visitorsBefore := visitors copy.
	[ LeGitAnnotationCompletionVisitor
		initialize;
		initialize.
	self
		assert: (visitors occurrencesOf: LeGitAnnotationCompletionVisitor)
		equals: 1 ]
		ensure: [ visitors
				removeAll;
				addAll: visitorsBefore ].
	^ visitors
]
