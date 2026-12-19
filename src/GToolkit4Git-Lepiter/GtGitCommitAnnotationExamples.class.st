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
GtGitCommitAnnotationExamples >> commitAnnotationMenu [
	<gtExample>
	^ self
		withExampleCommitDo: [ :commit | 
			| menu labels |
			menu := GtGitCommitAnnotationTarget
					menuItemsForObject: commit
					hostElement: BlElement new.
			labels := menu items collect: [ :each | each gtItemLabel asString ].
			self assert: labels size equals: 3.
			self assert: labels first equals: 'Browse ' , commit shortId.
			self assert: labels second equals: 'Copy id ' , commit id.
			self
				assert: labels third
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
						value: [ :button | button label asString ] equals: commit shortId ].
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
	| directory repository file workingCopy |
	directory := FileLocator temp
			/ ('gt4git-commit-annotation-example-' , UUID new asString).
	repository := GtIceRepositoryCreator new
			location: directory;
			createNewRepositoryNamed: self exampleRepositoryName.
	file := repository location / 'example.txt'.
	file
		writeStreamDo: [ :out | 
			(ZnNewLineWriterStream on: out)
				<< 'example';
				cr ].
	repository addFileToIndex: file basename.
	workingCopy := repository workingCopy.
	workingCopy
		commitChanges: workingCopy diffToReferenceCommit
		withMessage: 'Example commit'
		force: true.
	IceRepository registerRepository: repository.
	^ [ aBlock value: repository headCommit ]
		ensure: [ IceRepository unregisterRepository: repository ifAbsent: [  ].
			directory ensureDeleteAll ]
]
