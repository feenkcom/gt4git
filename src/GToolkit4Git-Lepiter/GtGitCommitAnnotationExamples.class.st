Class {
	#name : #GtGitCommitAnnotationExamples,
	#superclass : #Object,
	#category : #'GToolkit4Git-Lepiter-Examples'
}

{ #category : #examples }
GtGitCommitAnnotationExamples >> abbreviatedCommitAnnotation [
	<gtExample>
	^ self
		withExampleCommitDo: [ :commit | 
			| annotation |
			annotation := self
					annotationFor: (self linkStringForCommitId: commit shortId).
			self assert: annotation repositoryName equals: self exampleRepositoryName.
			self assert: annotation commitId equals: commit shortId.
			self assert: annotation isDefined.
			self assert: annotation imageObject id equals: commit id.
			annotation ]
]

{ #category : #support }
GtGitCommitAnnotationExamples >> annotationFor: aString [
	^ ((LeParser parse: aString) // LeGitCommitAnnotationNode) anyOne
]

{ #category : #examples }
GtGitCommitAnnotationExamples >> browseRepositoryFromCommitAnnotation [
	<gtExample>
	<return: #GtExampleResultWithResources>
	^ self
		withExampleCommitDo: [ :commit | 
			| action host tool |
			action := (GtGitCommitAnnotationTarget actionsForObject: commit)
					detect: [ :each | each label = 'Browse repository' ].
			host := BlElement new.
			host
				when: GtPhlowObjectToSpawn
				do: [ :event | 
					tool := event tool.
					event consumed: true ].
			action performActionOn: host.
			self assert: (tool isKindOf: GtGitPhlowTool).
			self assert: (tool repository isKindOf: GtGitRepository).
			self assert: tool repository icebergRepository == commit repository.
			tool ]
]

{ #category : #examples }
GtGitCommitAnnotationExamples >> commitAnnotationMenu [
	<gtExample>
	<return: #GtExampleResultWithResources>
	^ self
		withExampleCommitDo: [ :commit | 
			| menu labels |
			menu := GtGitCommitAnnotationTarget
					menuItemsForObject: commit
					hostElement: BlElement new.
			labels := menu items collect: [ :each | each gtItemLabel asString ].
			self assert: labels size equals: 4.
			self
				assert: labels first
				equals: 'Browse repository ' , self exampleRepositoryName.
			self
				assert: labels second
				equals: 'Browse commit ' , self exampleRepositoryName , '/' , commit shortId.
			self assert: labels third equals: 'Copy id ' , commit id.
			self
				assert: labels fourth
				equals: 'Copy lepiter link ' , commit gtGitCommitAnnotationLink.
			self
				assert: commit gtGitCommitAnnotationLink
				equals: '{{gtGitCommit:' , self exampleRepositoryName , '|commit=' , commit shortId
						, '}}'.
			menu ]
]

{ #category : #examples }
GtGitCommitAnnotationExamples >> commitAnnotationScripter [
	<gtExample>
	^ self
		withExampleCommitDo: [ :commit | 
			| page element scripter |
			page := LeUIByScripterExamples new pageOne.
			page snippetBuilder
				string: (self linkStringForCommitId: commit shortId);
				add.
			element := LeUIByScripterExamples new pageInPager: page.
			scripter := LeUIByScripterExamples new scripterWithElement: [ element ].
			scripter
				assertStep: [ :step | 
					step
						label: 'Commit link is rendered';
						// LeTextSnippetAttributeLabelElementId;
						value: [ :button | button label asString ]
							equals: self exampleRepositoryName , '@' , commit shortId ].
			scripter ]
]

{ #category : #support }
GtGitCommitAnnotationExamples >> exampleRepositoryName [
	^ 'gt4git-commit-annotation-example'
]

{ #category : #examples }
GtGitCommitAnnotationExamples >> fullCommitAnnotation [
	<gtExample>
	^ self
		withExampleCommitDo: [ :commit | 
			| annotation |
			annotation := self annotationFor: (self linkStringForCommitId: commit id).
			self assert: annotation commitId equals: commit id.
			self assert: annotation isDefined.
			self assert: annotation imageObject id equals: commit id.
			annotation ]
]

{ #category : #private }
GtGitCommitAnnotationExamples >> keep: aTemporaryRepository alive: anObject [
	(anObject isKindOf: SmaCCParseNode)
		ifTrue: [ anObject attributeNamed: #temporaryRepository put: aTemporaryRepository.
			^ anObject ].
	(anObject respondsTo: #userData)
		ifTrue: [ anObject userData at: #temporaryRepository put: aTemporaryRepository.
			^ anObject ].
	^ GtExampleResultWithResources
		result: anObject
		resources: {aTemporaryRepository}
]

{ #category : #support }
GtGitCommitAnnotationExamples >> linkStringForCommitId: aCommitId [
	^ '{{gtGitCommit:' , self exampleRepositoryName , '|commit=' , aCommitId , '}}'
]

{ #category : #examples }
GtGitCommitAnnotationExamples >> missingCommitAnnotation [
	<gtExample>
	^ self
		withExampleCommitDo: [ :commit | 
			| annotation |
			annotation := self annotationFor: (self linkStringForCommitId: 'ffffffff').
			self assert: annotation commitId equals: 'ffffffff'.
			self assert: annotation repository notNil.
			self assert: annotation isDefined equals: false.
			self assert: annotation imageObject isNil.
			annotation ]
]

{ #category : #examples }
GtGitCommitAnnotationExamples >> missingCommitArgumentAnnotation [
	<gtExample>
	| annotation |
	annotation := self annotationFor: '{{gtGitCommit:gt4git}}'.
	self assert: annotation repositoryName equals: 'gt4git'.
	self assert: annotation commitId isNil.
	self assert: annotation isDefined equals: false.
	^ annotation
]

{ #category : #examples }
GtGitCommitAnnotationExamples >> missingRepositoryCommitAnnotation [
	<gtExample>
	| annotation |
	annotation := self
			annotationFor: '{{gtGitCommit:repository-that-does-not-exist|commit=920da2b}}'.
	self assert: annotation repositoryName equals: 'repository-that-does-not-exist'.
	self assert: annotation commitId equals: '920da2b'.
	self assert: annotation isDefined equals: false.
	self assert: annotation imageObject isNil.
	^ annotation
]

{ #category : #support }
GtGitCommitAnnotationExamples >> withExampleCommitDo: aBlock [
	| aTemporaryRepository |
	aTemporaryRepository := GtTemporaryGitRepository
			named: self exampleRepositoryName.
	^ self
		keep: aTemporaryRepository
		alive: (aBlock
				value: (aTemporaryRepository
						commitFileNamed: 'example.txt'
						contents: 'example'
						message: 'Example commit'))
]
