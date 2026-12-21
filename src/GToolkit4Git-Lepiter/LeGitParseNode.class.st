Class {
	#name : #LeGitParseNode,
	#superclass : #SmaCCParseNode,
	#category : #'GToolkit4Git-Lepiter'
}

{ #category : #generated }
LeGitParseNode >> acceptVisitor: aGitParseVisitor [
	^ aGitParseVisitor visitGitParse: self
]
