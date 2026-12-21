Class {
	#name : #LeGitAnnotationParser,
	#superclass : #SmaCCGLRParser,
	#category : #'GToolkit4Git-Lepiter'
}

{ #category : #'generated-accessing' }
LeGitAnnotationParser class >> cacheId [
	^'2026-12-19T00:17:39.690376-03:00'
]

{ #category : #generated }
LeGitAnnotationParser class >> definitionComment [
"%prefix Le;
%suffix Node;
%root GitParse;
%glr;
%hierarchy GitAnnotation (GitRepositoryAnnotation GitCommitAnnotation);
%hierarchy GitArgument (GitCommitArgument GitLabelArgument);
%start GitRepositoryAnnotation GitCommitAnnotation;
<word>
	: [^\|\}=\s]+
	;
<whitespace>
	: \s+
	;
GitRepositoryAnnotation
	: GitRepositoryName 'repository' (""|"" 'bar' (GitLabelArgument 'argument')?)* {{}}
	;
GitCommitAnnotation
	: GitRepositoryName 'repository' (""|"" 'bar' (GitArgument 'argument')?)* {{}}
	;
GitRepositoryName
	: <word> 'value' {{}}
	;
GitArgument
	: GitCommitArgument
	| GitLabelArgument
	;
GitCommitArgument
	: ""commit"" 'name' ""="" 'equals' <word> 'value' {{}}
	;
GitLabelArgument
	: ""label"" 'name' ""="" 'equals' (<word> 'word')+ {{}}
	;"
]

{ #category : #initialization }
LeGitAnnotationParser class >> initialize [
	LeParser annotationParsers
		at: 'gtGitRepository'
		put: [ :parser | 
			parser
				spawnParser: self
				startingAt: self startingStateForGitRepositoryAnnotation ].
	LeParser annotationParsers
		at: 'gtGitCommit'
		put: [ :parser | parser spawnParser: self startingAt: self startingStateForGitCommitAnnotation ]
]

{ #category : #initialization }
LeGitAnnotationParser class >> obsolete [
	LeParser annotationParsers removeKey: 'gtGitRepository' ifAbsent: [  ].
	LeParser annotationParsers removeKey: 'gtGitCommit' ifAbsent: [  ].
	^ super obsolete
]

{ #category : #generated }
LeGitAnnotationParser class >> reduceTable [
^#(
	#(14 1 #reduceActionForGitRepositoryName1: 504833 false) 
	#(10 0 #reduceActionFor______bar___GitLabelArgument__argument_____1: 348161 false) 
	#(13 0 #reduceActionFor______bar___GitLabelArgument__argument_____1: 456705 false) 
	#(8 2 #reduceActionForGitRepositoryAnnotation1: 288769 false) 
	#(11 2 #reduceActionForGitCommitAnnotation1: 401409 false) 
	#(9 1 #reduceActionFor______bar___GitLabelArgument__argument____1: 348161 false) 
	#(10 2 #reduceActionFor______bar___GitLabelArgument__argument_____2: 348162 false) 
	#(12 1 #reduceActionFor______bar___GitLabelArgument__argument____1: 456705 false) 
	#(13 2 #reduceActionFor______bar___GitLabelArgument__argument_____2: 456706 false) 
	#(9 2 #reduceActionFor______bar___GitLabelArgument__argument____2: 348162 false) 
	#(12 2 #reduceActionFor______bar___GitLabelArgument__argument____2: 456706 false) 
	#(15 1 #liftFirstValue: 549889 false) 
	#(15 1 #liftFirstValue: 549890 false) 
	#(18 1 #liftFirstValue: 731137 false) 
	#(19 1 #reduceActionFor__word___word___1: 731137 false) 
	#(17 3 #reduceActionForGitLabelArgument1: 681985 false) 
	#(16 3 #reduceActionForGitCommitArgument1: 607233 false) 
	#(19 2 #reduceActionFor__word___word___2: 731138 false)
	).
]

{ #category : #'generated-accessing' }
LeGitAnnotationParser class >> scannerClass [
	^LeGitAnnotationScanner
]

{ #category : #generated }
LeGitAnnotationParser class >> startingStateForGitCommitAnnotation [
	^ 2
]

{ #category : #generated }
LeGitAnnotationParser class >> startingStateForGitRepositoryAnnotation [
	^ 1
]

{ #category : #generated }
LeGitAnnotationParser class >> symbolNames [
	^ #('"="' '"commit"' '"label"' '"|"' '<word>' '<whitespace>' 'B e g i n' 'GitRepositoryAnnotation' '("|" ''bar'' (GitLabelArgument ''argument'')?)' '("|" ''bar'' (GitLabelArgument ''argument'')?)*' 'GitCommitAnnotation' '("|" ''bar'' (GitArgument ''argument'')?)' '("|" ''bar'' (GitArgument ''argument'')?)*' 'GitRepositoryName' 'GitArgument' 'GitCommitArgument' 'GitLabelArgument' '(<word> ''word'')' '(<word> ''word'')+' 'E O F' 'error')
]

{ #category : #generated }
LeGitAnnotationParser class >> symbolTypes [
	^ #(#SmaCCToken #SmaCCToken #SmaCCToken #SmaCCToken #SmaCCToken #SmaCCToken #LeGitRepositoryAnnotationNode #LeGitRepositoryAnnotationNode #OrderedCollection #OrderedCollection #LeGitCommitAnnotationNode #OrderedCollection #OrderedCollection #LeGitRepositoryNameNode #LeGitArgumentNode #LeGitCommitArgumentNode #LeGitLabelArgumentNode #SmaCCToken #OrderedCollection #SmaCCToken #SmaCCErrorNode)
]

{ #category : #generated }
LeGitAnnotationParser class >> transitionTable [
^#(
#[1 0 13 0 5 0 17 0 8 0 21 0 14] 
#[1 0 13 0 5 0 25 0 11 0 29 0 14] 
#[0 0 6 0 4 0 20] 
#[0 0 0 0 20] 
#[1 0 10 0 4 0 33 0 10 0 10 0 20] 
#[0 0 0 0 20] 
#[1 0 14 0 4 0 37 0 13 0 14 0 20] 
#[1 0 41 0 4 0 45 0 9 0 18 0 20] 
#[1 0 49 0 4 0 53 0 12 0 22 0 20] 
#[1 0 57 0 3 0 26 0 4 0 61 0 17 0 26 0 20] 
#[0 0 30 0 4 0 20] 
#[1 0 65 0 2 0 57 0 3 0 34 0 4 0 69 0 15 0 69 0 16 0 69 0 17 0 34 0 20] 
#[0 0 38 0 4 0 20] 
#[0 0 81 0 1] 
#[0 0 42 0 4 0 20] 
#[0 0 85 0 1] 
#[0 0 46 0 4 0 20] 
#[0 0 50 0 4 0 20] 
#[0 0 54 0 4 0 20] 
#[1 0 93 0 5 0 93 0 18 0 97 0 19] 
#[0 0 101 0 5] 
#[0 0 58 0 4 0 5 0 20] 
#[0 0 62 0 4 0 5 0 20] 
#[1 0 66 0 4 0 105 0 5 0 105 0 18 0 66 0 20] 
#[0 0 70 0 4 0 20] 
#[0 0 74 0 4 0 5 0 20]
	).
]

{ #category : #'generated-reduction actions' }
LeGitAnnotationParser >> reduceActionForGitCommitAnnotation1: nodes [
	| result |
	result := LeGitCommitAnnotationNode new.
	result repository: (nodes at: 1).
	result addTokens: ((nodes at: 2) at: 1) to: result bars.
	result addNodes: ((nodes at: 2) at: 2) to: result arguments.
	^ result
]

{ #category : #'generated-reduction actions' }
LeGitAnnotationParser >> reduceActionForGitCommitArgument1: nodes [
	| result |
	result := LeGitCommitArgumentNode new.
	result name: (nodes at: 1).
	result equals: (nodes at: 2).
	result value: (nodes at: 3).
	^ result
]

{ #category : #'generated-reduction actions' }
LeGitAnnotationParser >> reduceActionForGitLabelArgument1: nodes [
	| result |
	result := LeGitLabelArgumentNode new.
	result name: (nodes at: 1).
	result equals: (nodes at: 2).
	result addTokens: (nodes at: 3) to: result words.
	^ result
]

{ #category : #'generated-reduction actions' }
LeGitAnnotationParser >> reduceActionForGitRepositoryAnnotation1: nodes [
	| result |
	result := LeGitRepositoryAnnotationNode new.
	result repository: (nodes at: 1).
	result addTokens: ((nodes at: 2) at: 1) to: result bars.
	result addNodes: ((nodes at: 2) at: 2) to: result arguments.
	^ result
]

{ #category : #'generated-reduction actions' }
LeGitAnnotationParser >> reduceActionForGitRepositoryName1: nodes [
	| result |
	result := LeGitRepositoryNameNode new.
	result value: (nodes at: 1).
	^ result
]

{ #category : #'generated-reduction actions' }
LeGitAnnotationParser >> reduceActionFor______bar___GitLabelArgument__argument____1: nodes [
	| result |
	result := Array new: 2.
	result at: 1 put: (nodes at: 1).
	^ result
]

{ #category : #'generated-reduction actions' }
LeGitAnnotationParser >> reduceActionFor______bar___GitLabelArgument__argument____2: nodes [
	| result |
	result := Array new: 2.
	result at: 1 put: (nodes at: 1).
	result at: 2 put: (nodes at: 2).
	^ result
]

{ #category : #'generated-reduction actions' }
LeGitAnnotationParser >> reduceActionFor______bar___GitLabelArgument__argument_____1: nodes [
	| result |
	result := Array new: 2.
	result at: 1 put: (OrderedCollection new: 2).
	result at: 2 put: (OrderedCollection new: 2).
	^ result
]

{ #category : #'generated-reduction actions' }
LeGitAnnotationParser >> reduceActionFor______bar___GitLabelArgument__argument_____2: nodes [
	| result |
	result := nodes at: 1.
	self add: ((nodes at: 2) at: 1) to: (result at: 1).
	self add: ((nodes at: 2) at: 2) to: (result at: 2).
	^ result
]

{ #category : #'generated-reduction actions' }
LeGitAnnotationParser >> reduceActionFor__word___word___1: nodes [
	| result |
	result := OrderedCollection new: 2.
	self add: (nodes at: 1) to: result.
	^ result
]

{ #category : #'generated-reduction actions' }
LeGitAnnotationParser >> reduceActionFor__word___word___2: nodes [
	| result |
	result := nodes at: 1.
	self add: (nodes at: 2) to: result.
	^ result
]
