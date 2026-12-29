"
I show how git repository and git commit annotations are exported to HTML by {{gtClass:LeGitAnnotationHtmlVisitor}} and {{gtClass:LeGitAnnotationHtmlPostAbstractVisitor}} and to Markdown by {{gtClass:LeGitAnnotationMarkdownVisitor}}.
"
Class {
	#name : #LeGitAnnotationExportExamples,
	#superclass : #Object,
	#traits : 'TLeHtmlContentAssertions',
	#classTraits : 'TLeHtmlContentAssertions classTrait',
	#category : #'GToolkit4Git-Lepiter-Examples'
}

{ #category : #examples }
LeGitAnnotationExportExamples >> htmlHeaderWithGitAnnotation [
	<gtExample>
	<return: #LeHtmlVisitorHolder>
	| snippet context visitor html |
	snippet := LeTextSnippet
			string: '### Fixed in {{gtGitCommit:gt4git|commit=920da2b}}'.
	visitor := LeHtmlVisitor new
			context: (context := LeHtmlContext new resources: LeExportResources new).
	html := visitor contentsFor: snippet.
	self assertHtml: html includes: 'id="fixed-in"'.
	self
		assertHtml: html
		includes: '<code class="annotation annotation-label annotation-label-git-commit">gt4git@920da2b</code>'.
	^ LeHtmlVisitorHolder new
		visitor: visitor;
		snippet: snippet
]

{ #category : #examples }
LeGitAnnotationExportExamples >> htmlTextSnippetWithGitAnnotations [
	<gtExample>
	<return: #LeHtmlVisitorHolder>
	| snippet context visitor html |
	snippet := self textSnippetWithGitAnnotations.
	visitor := LeHtmlVisitor new
			context: (context := LeHtmlContext new resources: LeExportResources new).
	html := visitor contentsFor: snippet.
	self
		assertHtml: html
		includes: '<code class="annotation annotation-label annotation-label-git-repository">no-such-repository</code>'.
	self
		assertHtml: html
		includes: '<code class="annotation annotation-label annotation-label-git-commit">no-such-repository@920da2b</code>'.
	self
		assertHtml: html
		includes: '<code class="annotation annotation-label annotation-label-git-commit">the fix</code>'.
	self assert: context log asArray isEmpty.
	^ LeHtmlVisitorHolder new
		visitor: visitor;
		snippet: snippet
]

{ #category : #examples }
LeGitAnnotationExportExamples >> markdownLabelWithBacktick [
	<gtExample>
	<return: #LeMarkdownPageExporter>
	| page exporter |
	page := LePage named: 'Git label'.
	page
		addSnippet: (LeTextSnippet
				string: 'See {{gtGitCommit:gt4git|commit=920da2b|label=a `b` c}}.').
	exporter := LeMarkdownPageExporter new
			page: page;
			export.
	self assert: (exporter contents includesSubstring: 'See `a ''b'' c`.').
	self assert: exporter diagnostics isEmpty.
	^ exporter
]

{ #category : #examples }
LeGitAnnotationExportExamples >> markdownPageWithGitAnnotations [
	<gtExample>
	<return: #LeMarkdownPageExporter>
	| page exporter |
	page := LePage named: 'Git annotations'.
	page addSnippet: self textSnippetWithGitAnnotations.
	exporter := LeMarkdownPageExporter new
			page: page;
			export.
	self
		assert: (exporter contents
				includesSubstring: 'Use `no-such-repository` at `no-such-repository@920da2b` or `the fix`').
	self assert: exporter diagnostics isEmpty.
	^ exporter
]

{ #category : #examples }
LeGitAnnotationExportExamples >> postAbstractTextSnippetWithGitAnnotations [
	<gtExample>
	<return: #LeHtmlVisitorHolder>
	| snippet visitor html |
	snippet := self textSnippetWithGitAnnotations.
	visitor := LeHtmlTextSnippetPostAbstractVisitor new
			context: LeHtmlContext new;
			snippet: snippet.
	html := visitor contentsFor: snippet.
	self
		assertHtml: html
		equals: 'Use no-such-repository at no-such-repository@920da2b or the fix'.
	^ LeHtmlVisitorHolder new
		visitor: visitor;
		snippet: snippet
]

{ #category : #examples }
LeGitAnnotationExportExamples >> registrationIsIdempotent [
	<gtExample>
	<return: #Array>
	| registries before |
	registries := {LeHtmlTextSnippetVisitor componentVisitorClasses
				-> LeGitAnnotationHtmlVisitor.
			LeHtmlTextSnippetPostAbstractVisitor componentVisitorClasses
				-> LeGitAnnotationHtmlPostAbstractVisitor.
			LeMarkdownTextSnippetVisitor componentVisitorClasses
				-> LeGitAnnotationMarkdownVisitor}.
	before := registries collect: [ :each | each key copy ].
	[ LeGitAnnotationHtmlVisitor
		initialize;
		initialize.
	LeGitAnnotationHtmlPostAbstractVisitor
		initialize;
		initialize.
	LeGitAnnotationMarkdownVisitor
		initialize;
		initialize.
	registries
		do: [ :each | self assert: (each key occurrencesOf: each value) equals: 1 ] ]
		ensure: [ registries
				with: before
				do: [ :each :classes | 
					each key
						removeAll;
						addAll: classes ] ].
	^ registries
]

{ #category : #examples }
LeGitAnnotationExportExamples >> resourceExportOfGitAnnotationsHasNoResources [
	<gtExample>
	<return: #LeExportVisitorHolder>
	| snippet resources visitor fileStore |
	snippet := self textSnippetWithGitAnnotations.
	visitor := LeExportVisitor new
			context: (LeExportContext new
					resources: (resources := LeExportResources new);
					fileStore: (fileStore := LeExportMemoryStore new)).
	snippet acceptVisitor: visitor.
	self assert: resources size equals: 0.
	self assert: fileStore hasChildren not.
	^ LeExportVisitorHolder new
		visitor: visitor;
		snippet: snippet
]

{ #category : #support }
LeGitAnnotationExportExamples >> textSnippetWithGitAnnotations [
	<gtExample>
	<return: #LeTextSnippet>
	^ LeTextSnippet
		string: 'Use {{gtGitRepository:no-such-repository}} at {{gtGitCommit:no-such-repository|commit=920da2b}} or {{gtGitCommit:no-such-repository|commit=920da2b|label=the fix}}'
]
