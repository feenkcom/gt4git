"
I write git repository and git commit annotations into the HTML export of a text snippet, see {{gtClass:LeHtmlTextSnippetVisitor}}.
"
Class {
	#name : #LeGitAnnotationHtmlVisitor,
	#superclass : #Object,
	#traits : 'TSmaCCComponentVisitor + (TLeGitParseNodeVisitor - {#acceptNode:})',
	#classTraits : 'TSmaCCComponentVisitor classTrait + TLeGitParseNodeVisitor classTrait',
	#category : #'GToolkit4Git-Lepiter'
}

{ #category : #initialization }
LeGitAnnotationHtmlVisitor class >> initialize [
	LeHtmlTextSnippetVisitor addComponentVisitorClass: self
]

{ #category : #initialization }
LeGitAnnotationHtmlVisitor class >> obsolete [
	LeHtmlTextSnippetVisitor removeComponentVisitorClass: self.
	^ super obsolete
]

{ #category : #accessing }
LeGitAnnotationHtmlVisitor >> context [
	^ self composite context
]

{ #category : #visiting }
LeGitAnnotationHtmlVisitor >> visitGitCommitAnnotation: anAnnotation [
	self writeAnnotation: anAnnotation cssClass: 'annotation-label-git-commit'
]

{ #category : #visiting }
LeGitAnnotationHtmlVisitor >> visitGitRepositoryAnnotation: anAnnotation [
	self writeAnnotation: anAnnotation cssClass: 'annotation-label-git-repository'
]

{ #category : #private }
LeGitAnnotationHtmlVisitor >> writeAnnotation: anAnnotation cssClass: aCssClass [
	anAnnotation repositoryName ifNil: [ ^ self ].
	self context html
		inlineTag: 'code'
		attributes: {'class'.
				'annotation annotation-label ' , aCssClass}
		with: anAnnotation exportLabel
]
