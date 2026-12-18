Class {
	#name : #GtGitRepositoryAnnotationExamples,
	#superclass : #Object,
	#category : #'GToolkit4Git-Examples'
}

{ #category : #examples }
GtGitRepositoryAnnotationExamples >> missingRepositoryAnnotation [
	<gtExample>
	| annotation |
	annotation := ((LeParser
			parse: '{{gtGitRepository:repository-that-does-not-exist}}')
			// LeGitRepositoryAnnotationNode) anyOne.
	self assert: annotation repositoryName equals: 'repository-that-does-not-exist'.
	self assert: annotation isDefined equals: false.
	self assert: annotation imageObject isNil.
	^ annotation
]

{ #category : #examples }
GtGitRepositoryAnnotationExamples >> registeredRepositoryAnnotation [
	<gtExample>
	| annotation |
	annotation := ((LeParser parse: '{{gtGitRepository:gt4git}}')
			// LeGitRepositoryAnnotationNode) anyOne.
	self assert: annotation repositoryName equals: 'gt4git'.
	self assert: annotation isDefined.
	self assert: annotation imageObject name equals: 'gt4git'.
	^ annotation
]

{ #category : #examples }
GtGitRepositoryAnnotationExamples >> repositoryAnnotationButtonOpensGitTool [
	<gtExample>
	| text attribute button scripter tool |
	text := self styledRepositoryText.
	attribute := (text attributesAt: 1)
			detect: [ :each | each isKindOf: GtButtonAttribute ].
	button := attribute stencil build.
	scripter := BlScripter new element: button.
	button
		when: GtPhlowObjectToSpawn
		do: [ :event | 
			tool := event tool.
			event consumed: true ].
	scripter clickStep: [ :step | step label: 'Open repository from Lepiter link' ].
	self assert: (tool isKindOf: GtGitPhlowTool).
	self assert: tool repository name equals: 'gt4git'.
	^ scripter
]

{ #category : #examples }
GtGitRepositoryAnnotationExamples >> repositoryAnnotationMenu [
	<gtExample>
	| menu labels |
	menu := GtGitRepositoryAnnotationTarget
			menuItemsForObject: (GtGitRepository forRepoNamed: 'gt4git')
			hostElement: BlElement new.
	labels := menu items collect: [ :each | each gtItemLabel asString ].
	self assert: labels size equals: 3.
	self assert: labels first equals: 'Browse'.
	self assert: labels second equals: 'Copy name'.
	self assert: (labels third beginsWith: 'Copy lepiter link').
	^ menu
]

{ #category : #examples }
GtGitRepositoryAnnotationExamples >> repositoryAnnotationPage [
	<gtExample>
	| page |
	page := LeUIByScripterExamples new pageOne.
	page snippetBuilder
		string: '{{gtGitRepository:gt4git}}';
		add.
	^ page
]

{ #category : #examples }
GtGitRepositoryAnnotationExamples >> repositoryAnnotationScripter [
	<gtExample>
	| page element scripter |
	page := self repositoryAnnotationPage.
	element := LeUIByScripterExamples new pageInPager: page.
	scripter := LeUIByScripterExamples new scripterWithElement: [ element ].
	scripter
		assertStep: [ :step | 
			step
				label: 'Repository link is rendered';
				// LeTextSnippetAttributeLabelElementId;
				value: [ :button | button label asString ] equals: 'gt4git' ].
	^ scripter
]

{ #category : #examples }
GtGitRepositoryAnnotationExamples >> styledRepositoryText [
	<gtExample>
	| string snippet text styler |
	string := '{{gtGitRepository:gt4git}}'.
	snippet := LeTextSnippet new string: string.
	text := snippet text.
	styler := LeSnippetStyler new snippetViewModel: snippet asSnippetViewModel.
	styler style: text ast: (LeParser parse: string).
	^ text
]
