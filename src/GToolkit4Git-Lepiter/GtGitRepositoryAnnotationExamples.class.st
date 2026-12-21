Class {
	#name : #GtGitRepositoryAnnotationExamples,
	#superclass : #Object,
	#category : #'GToolkit4Git-Lepiter-Examples'
}

{ #category : #support }
GtGitRepositoryAnnotationExamples >> exampleLinkString [
	^ '{{gtGitRepository:' , self exampleRepositoryName , '}}'
]

{ #category : #support }
GtGitRepositoryAnnotationExamples >> exampleRepositoryName [
	^ 'gt4git-annotation-example'
]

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
	^ self
		withExampleRepositoryDo: [ | annotation |
			annotation := ((LeParser parse: self exampleLinkString)
					// LeGitRepositoryAnnotationNode) anyOne.
			self assert: annotation repositoryName equals: self exampleRepositoryName.
			self assert: annotation isDefined.
			self assert: annotation imageObject name equals: self exampleRepositoryName.
			annotation ]
]

{ #category : #examples }
GtGitRepositoryAnnotationExamples >> repositoryAnnotationButtonOpensGitTool [
	<gtExample>
	^ self
		withExampleRepositoryDo: [ | text attribute button scripter tool |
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
			scripter
				clickStep: [ :step | step label: 'Open repository from Lepiter link' ].
			self assert: (tool isKindOf: GtGitPhlowTool).
			self assert: tool repository name equals: self exampleRepositoryName.
			scripter ]
]

{ #category : #examples }
GtGitRepositoryAnnotationExamples >> repositoryAnnotationMenu [
	<gtExample>
	| menu labels name |
	name := self exampleRepositoryName.
	menu := GtGitRepositoryAnnotationTarget
			menuItemsForObject: (GtGitRepository fromIcebergRepository: (IceLibgitRepository new name: name))
			hostElement: BlElement new.
	labels := menu items collect: [ :each | each gtItemLabel asString ].
	self assert: labels size equals: 3.
	self assert: labels first equals: 'Browse ' , name.
	self assert: labels second equals: 'Copy name ' , name.
	self assert: labels third equals: 'Copy lepiter link ' , self exampleLinkString.
	^ menu
]

{ #category : #examples }
GtGitRepositoryAnnotationExamples >> repositoryAnnotationPage [
	<gtExample>
	| page |
	page := LeUIByScripterExamples new pageOne.
	page snippetBuilder
		string: self exampleLinkString;
		add.
	^ page
]

{ #category : #examples }
GtGitRepositoryAnnotationExamples >> repositoryAnnotationScripter [
	<gtExample>
	^ self
		withExampleRepositoryDo: [ | page element scripter |
			page := self repositoryAnnotationPage.
			element := LeUIByScripterExamples new pageInPager: page.
			scripter := LeUIByScripterExamples new scripterWithElement: [ element ].
			scripter
				assertStep: [ :step | 
					step
						label: 'Repository link is rendered';
						// LeTextSnippetAttributeLabelElementId;
						value: [ :button | button label asString ]
							equals: self exampleRepositoryName ].
			scripter ]
]

{ #category : #examples }
GtGitRepositoryAnnotationExamples >> styledRepositoryText [
	<gtExample>
	^ self
		withExampleRepositoryDo: [ | string snippet text styler |
			string := self exampleLinkString.
			snippet := LeTextSnippet new string: string.
			text := snippet text.
			styler := LeSnippetStyler new snippetViewModel: snippet asSnippetViewModel.
			styler style: text ast: (LeParser parse: string).
			text ]
]

{ #category : #support }
GtGitRepositoryAnnotationExamples >> withExampleRepositoryDo: aBlock [
	| repository |
	(IceRepository registry
		anySatisfy: [ :each | each name = self exampleRepositoryName ])
		ifTrue: [ ^ aBlock value ].
	repository := IceLibgitRepository new name: self exampleRepositoryName.
	IceRepository registerRepository: repository.
	^ [ aBlock value ]
		ensure: [ IceRepository unregisterRepository: repository ifAbsent: [  ] ]
]
