Class {
	#name : #LeGitLabelArgumentNode,
	#superclass : #LeGitArgumentNode,
	#instVars : [
		'words'
	],
	#category : #'GToolkit4Git-Lepiter'
}

{ #category : #generated }
LeGitLabelArgumentNode >> acceptVisitor: aGitParseVisitor [
	^ aGitParseVisitor visitGitLabelArgument: self
]

{ #category : #generated }
LeGitLabelArgumentNode >> compositeTokenVariables [
	^ #(#words)
]

{ #category : #'generated-initialize-release' }
LeGitLabelArgumentNode >> initialize [
	super initialize.
	words := OrderedCollection new: 2.
]

{ #category : #accessing }
LeGitLabelArgumentNode >> label [
	^ words isEmpty
		ifTrue: [ '' ]
		ifFalse: [ (self completeSource
				copyFrom: words first startPosition
				to: words last stopPosition) asString ]
]

{ #category : #generated }
LeGitLabelArgumentNode >> words [
	^ words
]

{ #category : #generated }
LeGitLabelArgumentNode >> words: anOrderedCollection [
	words := anOrderedCollection
]
