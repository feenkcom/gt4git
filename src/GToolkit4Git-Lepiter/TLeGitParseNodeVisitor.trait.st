Trait {
	#name : #TLeGitParseNodeVisitor,
	#traits : 'TSmaCCParseNodeVisitor',
	#classTraits : 'TSmaCCParseNodeVisitor classTrait',
	#category : #'GToolkit4Git-Lepiter'
}

{ #category : #generated }
TLeGitParseNodeVisitor >> visitGitAnnotation: aGitAnnotation [
	^ self visitGitParse: aGitAnnotation
]

{ #category : #generated }
TLeGitParseNodeVisitor >> visitGitArgument: aGitArgument [
	^ self visitGitParse: aGitArgument
]

{ #category : #generated }
TLeGitParseNodeVisitor >> visitGitCommitAnnotation: aGitCommitAnnotation [
	^ self visitGitAnnotation: aGitCommitAnnotation
]

{ #category : #generated }
TLeGitParseNodeVisitor >> visitGitCommitArgument: aGitCommitArgument [
	^ self visitGitArgument: aGitCommitArgument
]

{ #category : #generated }
TLeGitParseNodeVisitor >> visitGitLabelArgument: aGitLabelArgument [
	^ self visitGitArgument: aGitLabelArgument
]

{ #category : #generated }
TLeGitParseNodeVisitor >> visitGitParse: aGitParse [
	^ self visitSmaCCParseNode: aGitParse
]

{ #category : #generated }
TLeGitParseNodeVisitor >> visitGitRepositoryAnnotation: aGitRepositoryAnnotation [
	^ self visitGitAnnotation: aGitRepositoryAnnotation
]

{ #category : #generated }
TLeGitParseNodeVisitor >> visitGitRepositoryName: aGitRepositoryName [
	^ self visitGitParse: aGitRepositoryName
]
