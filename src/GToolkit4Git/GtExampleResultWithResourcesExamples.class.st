"
I show {{gtClass:GtExampleResultWithResources}} holding a result and the views of the original result.
"
Class {
	#name : #GtExampleResultWithResourcesExamples,
	#superclass : #Object,
	#category : #'GToolkit4Git-Temporary'
}

{ #category : #examples }
GtExampleResultWithResourcesExamples >> originalViews [
	<gtExample>
	<return: #GtExampleResultWithResources>
	| aHolder aView someViews |
	aHolder := self resultWithResources.
	aView := aHolder gtResultViewsFor: GtPhlowView empty.
	someViews := aView views.
	self assert: someViews notEmpty.
	self assert: (someViews collect: #definingMethod) size equals: someViews size.
	self assert: (aHolder gtResourcesFor: GtPhlowView empty) isNil not.
	^ aHolder
]

{ #category : #examples }
GtExampleResultWithResourcesExamples >> resultWithResources [
	<gtExample>
	<return: #GtExampleResultWithResources>
	| aTemporaryRepository aResult aHolder |
	aTemporaryRepository := GtTemporaryGitRepository
			named: 'gt-temporary-git-example'.
	aResult := 'example result' asRopedText.
	aHolder := GtExampleResultWithResources
			result: aResult
			resources: {aTemporaryRepository}.
	self assert: aHolder result equals: aResult.
	self assert: aHolder resources first equals: aTemporaryRepository.
	^ aHolder
]
