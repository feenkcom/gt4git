"
I write git repository and git commit annotations into the Markdown export of a text snippet, see {{gtClass:LeMarkdownTextSnippetVisitor}}. The annotation becomes an inline code span with its label, the repository name or the commit id.
"
Class {
	#name : #LeGitAnnotationMarkdownVisitor,
	#superclass : #Object,
	#traits : 'TSmaCCComponentVisitor + (TLeGitParseNodeVisitor - {#acceptNode:})',
	#classTraits : 'TSmaCCComponentVisitor classTrait + TLeGitParseNodeVisitor classTrait',
	#category : #'GToolkit4Git-Lepiter'
}

{ #category : #initialization }
LeGitAnnotationMarkdownVisitor class >> initialize [
	LeMarkdownTextSnippetVisitor addComponentVisitorClass: self
]

{ #category : #initialization }
LeGitAnnotationMarkdownVisitor class >> obsolete [
	LeMarkdownTextSnippetVisitor removeComponentVisitorClass: self.
	^ super obsolete
]

{ #category : #visiting }
LeGitAnnotationMarkdownVisitor >> visitGitCommitAnnotation: anAnnotation [
	self writeAnnotation: anAnnotation
]

{ #category : #visiting }
LeGitAnnotationMarkdownVisitor >> visitGitRepositoryAnnotation: anAnnotation [
	self writeAnnotation: anAnnotation
]

{ #category : #private }
LeGitAnnotationMarkdownVisitor >> writeAnnotation: anAnnotation [
	anAnnotation repositoryName ifNil: [ ^ self ].
	self composite
		replace: anAnnotation parent
		with: '`' , (anAnnotation exportLabel copyReplaceAll: '`' with: '''') , '`'
]
