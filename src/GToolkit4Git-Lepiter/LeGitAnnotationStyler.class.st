"
I style {{gtClass:LeGitRepositoryAnnotationNode}} and {{gtClass:LeGitCommitAnnotationNode}} in Lepiter text snippets: a link button that opens the repository or the commit, with a context menu. An annotation whose repository or commit is not in the image is coloured as an error and has no button. I am registered in `LeSnippetStylerVisitor additionalStylers`, see {{gtMethod:LeGitAnnotationStyler class>>#initialize}}.
"
Class {
	#name : #LeGitAnnotationStyler,
	#superclass : #LeComponentStyler,
	#traits : 'TLeGitParseNodeVisitor',
	#classTraits : 'TLeGitParseNodeVisitor classTrait',
	#instVars : [
		'lastUniqueId'
	],
	#category : #'GToolkit4Git-Lepiter'
}

{ #category : #initialization }
LeGitAnnotationStyler class >> initialize [
	LeSnippetStylerVisitor additionalStylers addIfNotPresent: self
]

{ #category : #initialization }
LeGitAnnotationStyler class >> obsolete [
	LeSnippetStylerVisitor additionalStylers remove: self ifAbsent: [  ].
	^ super obsolete
]

{ #category : #initialization }
LeGitAnnotationStyler >> initialize [
	super initialize.
	lastUniqueId := 0
]

{ #category : #private }
LeGitAnnotationStyler >> nextUniqueId [
	lastUniqueId := lastUniqueId + 1.
	^ lastUniqueId
]

{ #category : #accessing }
LeGitAnnotationStyler >> snippetViewModel [
	^ self composite snippetViewModel
]

{ #category : #styling }
LeGitAnnotationStyler >> styleAnnotation: anAnnotation [
	| aColor |
	aColor := anAnnotation isDefined
			ifTrue: [ self composite styler theme markup foreground ]
			ifFalse: [ self composite styler theme link errorColor ].
	(self text
		from: anAnnotation parent startPosition
		to: anAnnotation parent stopPosition) foreground: aColor.
	anAnnotation isDefined ifTrue: [ self styleAutoHidingAnnotation: anAnnotation ]
]

{ #category : #styling }
LeGitAnnotationStyler >> styleButton: anAnnotation label: aLabel tool: aToolBlock [
	| anAttribute anId |
	anAnnotation isDefined ifFalse: [ ^ self ].
	anId := LeTextSnippetAttributeLabelElementId indexed: self nextUniqueId.
	anAttribute := GtButtonAttribute new
			beAppend;
			stencil: [ | button |
				button := LeSnippetStylerVisitor
						textLinkButtonPadding: (BlInsets top: 2)
						margin: BlInsets empty.
				button aptitude defaultFont: button theme editor defaultCodeFont.
				button
					addAptitude: (BrGlamorousWithExplicitContextMenuAptitude new
							handleSubmenu: [ anAnnotation contextMenuModelForHostElement: button ]).
				button
					id: anId;
					label: aLabel;
					action: [ :aButton | aButton phlow spawnTool: aToolBlock value ].
				button ].
	self text
		attribute: anAttribute
		from: anAnnotation parent startPosition
		to: anAnnotation parent stopPosition
]

{ #category : #accessing }
LeGitAnnotationStyler >> text [
	^ self composite text
]

{ #category : #visiting }
LeGitAnnotationStyler >> visitGitCommitAnnotation: anAnnotation [
	self styleAnnotation: anAnnotation.
	self
		styleButton: anAnnotation
		label: (anAnnotation hasLabel
				ifTrue: [ anAnnotation label ]
				ifFalse: [ anAnnotation imageObject
						ifNil: [ '' ]
						ifNotNil: [ :aCommit | anAnnotation repositoryName , '@' , aCommit shortId ] ])
		tool: [ GtInspectorTool forObject: anAnnotation imageObject ]
]

{ #category : #visiting }
LeGitAnnotationStyler >> visitGitRepositoryAnnotation: anAnnotation [
	self styleAnnotation: anAnnotation.
	self
		styleButton: anAnnotation
		label: anAnnotation exportLabel
		tool: [ GtGitPhlowTool new repository: anAnnotation imageObject ]
]
