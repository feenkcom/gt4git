Class {
	#name : #LeGitArgumentNode,
	#superclass : #LeGitParseNode,
	#instVars : [
		'name',
		'equals'
	],
	#category : #'GToolkit4Git-Lepiter'
}

{ #category : #generated }
LeGitArgumentNode >> acceptVisitor: aGitParseVisitor [
	^ aGitParseVisitor visitGitArgument: self
]

{ #category : #generated }
LeGitArgumentNode >> equals [
	^ equals
]

{ #category : #generated }
LeGitArgumentNode >> equals: aSmaCCToken [
	equals := aSmaCCToken
]

{ #category : #generated }
LeGitArgumentNode >> name [
	^ name
]

{ #category : #generated }
LeGitArgumentNode >> name: aSmaCCToken [
	name := aSmaCCToken
]

{ #category : #generated }
LeGitArgumentNode >> tokenVariables [
	^ #(#name #equals)
]
