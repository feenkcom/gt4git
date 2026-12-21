Class {
	#name : #LeGitRepositoryAnnotationNode,
	#superclass : #LeGitAnnotationNode,
	#category : #'GToolkit4Git-Lepiter'
}

{ #category : #generated }
LeGitRepositoryAnnotationNode >> acceptVisitor: aGitParseVisitor [
	^ aGitParseVisitor visitGitRepositoryAnnotation: self
]

{ #category : #accessing }
LeGitRepositoryAnnotationNode >> contextMenuModelForHostElement: aHostElement [
	^ GtGitRepositoryAnnotationTarget
		menuItemsForObject: self imageObject
		hostElement: aHostElement
]

{ #category : #accessing }
LeGitRepositoryAnnotationNode >> defaultExportLabel [
	^ self repositoryName ifNil: [ '' ]
]

{ #category : #accessing }
LeGitRepositoryAnnotationNode >> imageObject [
	^ self gitRepository
]
