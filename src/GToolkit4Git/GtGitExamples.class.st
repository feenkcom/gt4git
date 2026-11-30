Class {
	#name : #GtGitExamples,
	#superclass : #Object,
	#category : #'GToolkit4Git-Examples'
}

{ #category : #'examples - repository - model' }
GtGitExamples >> baselineChangesForTypedBaselineNames [
	"The repository form passes the names of its baseline tags as Strings, while the baselines
	are package names (Symbols): only the baselines whose names changed are removed or added"

	<gtExample>
	<return: #Array>
	| aModel changes |
	aModel := self basicRepositoryModel.
	changes := aModel
			baselineChangesFrom: #(#BaselineOfOne #BaselineOfTwo) asOrderedCollection
			to: #('BaselineOfOne' 'BaselineOfTwo' 'BaselineOfThree') asOrderedCollection.
	self assert: changes first asArray equals: #().
	self assert: changes second asArray equals: #('BaselineOfThree').

	changes := aModel
			baselineChangesFrom: #(#BaselineOfOne #BaselineOfTwo) asOrderedCollection
			to: #('BaselineOfTwo') asOrderedCollection.
	self assert: changes first asArray equals: #(#BaselineOfOne).
	self assert: changes second asArray equals: #().
	^ changes
]

{ #category : #'examples - repository - model' }
GtGitExamples >> basicRepositoryElement [
	<gtExample>
	<return: #GtGitRepositoryElement>
	| anElement |
	anElement := GtGitRepositoryElement new.
	^ anElement
]

{ #category : #'examples - repository - model' }
GtGitExamples >> basicRepositoryModel [
	<gtExample>
	<return: #GtGitRepository>
	| aModel |
	aModel := GtGitRepository new.
	self assert: aModel repository isNil.
	^ aModel
]

{ #category : #'examples - repository - model' }
GtGitExamples >> basicRepositoryViewModel [
	<gtExample>
	<return: #GtGitRepositoryViewModel>
	| aViewModel |
	aViewModel := GtGitRepositoryViewModel new.
	self assert: aViewModel hasRepository not.
	^ aViewModel
]

{ #category : #'examples - repository - model' }
GtGitExamples >> mockRepository [
	<gtExample>
	<return: #IceGitCliRepository>
	| aRepository |
	aRepository := IceRepository registry
			detect: [ :eachRepository | eachRepository name = 'gt4git' ]
			ifNone: [ IceLibgitRepository new name: 'gt4git-mock' ].
	self assert: aRepository isNotNil.
	^ aRepository
]

{ #category : #'examples - repository - model' }
GtGitExamples >> repositoryElement [
	<gtExample>
	<return: #GtGitRepositoryElement>
	| anElement aViewModel |
	anElement := self basicRepositoryElement.
	aViewModel := self repositoryViewModel.
	anElement repositoryViewModel: aViewModel.
	self assert: anElement repositoryViewModel equals: aViewModel.
	^ anElement
]

{ #category : #'examples - repository - model' }
GtGitExamples >> repositoryModel [
	<gtExample>
	<return: #GtGitRepository>
	| aModel aRepository |
	aModel := self basicRepositoryModel.
	aRepository := self mockRepository.
	aModel repository: aRepository.
	self assert: aModel repository equals: aRepository.
	^ aModel
]

{ #category : #'examples - repository - model' }
GtGitExamples >> repositoryViewModel [
	<gtExample>
	<return: #GtGitRepositoryViewModel>
	| aViewModel aModel |
	aViewModel := self basicRepositoryViewModel.
	aModel := self repositoryModel.
	aViewModel repositoryModel: aModel.
	self assert: aViewModel repositoryModel equals: aModel.
	^ aViewModel
]
