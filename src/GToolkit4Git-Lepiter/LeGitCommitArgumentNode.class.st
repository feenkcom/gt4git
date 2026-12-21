Class {
	#name : #LeGitCommitArgumentNode,
	#superclass : #LeGitArgumentNode,
	#instVars : [
		'value'
	],
	#category : #'GToolkit4Git-Lepiter'
}

{ #category : #generated }
LeGitCommitArgumentNode >> acceptVisitor: aGitParseVisitor [
	^ aGitParseVisitor visitGitCommitArgument: self
]

{ #category : #accessing }
LeGitCommitArgumentNode >> commitId [
	^ value ifNotNil: [ :aToken | aToken source ]
]

{ #category : #generated }
LeGitCommitArgumentNode >> tokenVariables [
	^ #(#value #name #equals)
]

{ #category : #generated }
LeGitCommitArgumentNode >> value [
	^ value
]

{ #category : #generated }
LeGitCommitArgumentNode >> value: aSmaCCToken [
	value := aSmaCCToken
]
