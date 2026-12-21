Class {
	#name : #LeGitRepositoryNameNode,
	#superclass : #LeGitParseNode,
	#instVars : [
		'value'
	],
	#category : #'GToolkit4Git-Lepiter'
}

{ #category : #generated }
LeGitRepositoryNameNode >> acceptVisitor: aGitParseVisitor [
	^ aGitParseVisitor visitGitRepositoryName: self
]

{ #category : #generated }
LeGitRepositoryNameNode >> tokenVariables [
	^ #(#value)
]

{ #category : #generated }
LeGitRepositoryNameNode >> value [
	^ value
]

{ #category : #generated }
LeGitRepositoryNameNode >> value: aSmaCCToken [
	value := aSmaCCToken
]
