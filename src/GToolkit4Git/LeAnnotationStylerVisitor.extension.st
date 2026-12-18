Extension { #name : #LeAnnotationStylerVisitor }

{ #category : #'*GToolkit4Git' }
LeAnnotationStylerVisitor >> visitGitCommitAnnotation: anAnnotation [
	self visitAnnotation: anAnnotation.
	self
		styleButton: anAnnotation
		for: anAnnotation imageObject
		defaultLabel: #shortId
		withTool: [ GtInspectorTool forObject: anAnnotation imageObject ]
]

{ #category : #'*GToolkit4Git' }
LeAnnotationStylerVisitor >> visitGitRepositoryAnnotation: anAnnotation [
	self visitAnnotation: anAnnotation.
	self
		styleButton: anAnnotation
		for: anAnnotation imageObject
		defaultLabel: #name
		withTool: [ GtGitPhlowTool new repository: anAnnotation imageObject ]
]
