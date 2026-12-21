"
I write the plain text of git repository and git commit annotations where HTML only allows text, for example in the abstract of a page, see {{gtClass:LeHtmlTextSnippetPostAbstractVisitor}}.
"
Class {
	#name : #LeGitAnnotationHtmlPostAbstractVisitor,
	#superclass : #Object,
	#traits : 'TSmaCCComponentVisitor + (TLeGitParseNodeVisitor - {#acceptNode:})',
	#classTraits : 'TSmaCCComponentVisitor classTrait + TLeGitParseNodeVisitor classTrait',
	#category : #'GToolkit4Git-Lepiter'
}

{ #category : #initialization }
LeGitAnnotationHtmlPostAbstractVisitor class >> initialize [
	LeHtmlTextSnippetPostAbstractVisitor addComponentVisitorClass: self
]

{ #category : #initialization }
LeGitAnnotationHtmlPostAbstractVisitor class >> obsolete [
	LeHtmlTextSnippetPostAbstractVisitor removeComponentVisitorClass: self.
	^ super obsolete
]

{ #category : #accessing }
LeGitAnnotationHtmlPostAbstractVisitor >> context [
	^ self composite context
]

{ #category : #visiting }
LeGitAnnotationHtmlPostAbstractVisitor >> visitGitCommitAnnotation: anAnnotation [
	self writeAnnotation: anAnnotation
]

{ #category : #visiting }
LeGitAnnotationHtmlPostAbstractVisitor >> visitGitRepositoryAnnotation: anAnnotation [
	self writeAnnotation: anAnnotation
]

{ #category : #private }
LeGitAnnotationHtmlPostAbstractVisitor >> writeAnnotation: anAnnotation [
	anAnnotation repositoryName ifNil: [ ^ self ].
	self context html escape: anAnnotation exportLabel
]
