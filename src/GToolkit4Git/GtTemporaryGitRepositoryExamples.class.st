"
I show the lifecycle of {{gtClass:GtTemporaryGitRepository}} in managed and unmanaged runs.
"
Class {
	#name : #GtTemporaryGitRepositoryExamples,
	#superclass : #Object,
	#category : #'GToolkit4Git-Temporary'
}

{ #category : #examples }
GtTemporaryGitRepositoryExamples >> committedFile [
	<gtExample>
	<return: #GtTemporaryGitRepository>
	| aTemporaryRepository aCommit |
	aTemporaryRepository := GtTemporaryGitRepository
			named: 'gt-temporary-git-example'.
	aCommit := aTemporaryRepository
			commitFileNamed: 'example.txt'
			contents: 'example'
			message: 'Example commit'.
	self assert: aCommit comment equals: 'Example commit'.
	self assert: aTemporaryRepository repository headCommit id equals: aCommit id.
	^ aTemporaryRepository
]

{ #category : #examples }
GtTemporaryGitRepositoryExamples >> finalizeTerminatesGitFileReaders [
	<gtExample>
	<return: #GtTemporaryGitRepository>
	| aTemporaryRepository aRepository aLocation aReader |
	aTemporaryRepository := GtTemporaryGitRepository
			named: 'gt-temporary-git-reader-example'.
	aTemporaryRepository
		commitFileNamed: 'example.txt'
		contents: 'example'
		message: 'Example commit'.
	aRepository := aTemporaryRepository repository.
	aLocation := aRepository location.
	aRepository headCommit fileSystem / 'example.txt'
		readStreamDo: [ :aStream | aStream upToEnd ].
	aReader := aRepository headCommit fileSystem fileSystem store gitFileReader.
	self assert: (aReader instVarNamed: 'externalProcess') notNil.
	aTemporaryRepository finalize.
	self assert: (aReader instVarNamed: 'externalProcess') isNil.
	self assert: aLocation exists not.
	^ aTemporaryRepository
]

{ #category : #examples }
GtTemporaryGitRepositoryExamples >> managedRunRemovesRepository [
	<gtExample>
	<noTest>
	<return: #GtTemporaryGitRepository>
	| aTestEnvironment aTemporaryRepository aLocation aRepository aService |
	aTestEnvironment := TestExecutionEnvironment new.
	DefaultExecutionEnvironment
		beActiveDuring: [ aTestEnvironment
				beActiveDuring: [ aService := aTestEnvironment findService: GtTemporaryGitRepositoryTestService.
					aTemporaryRepository := GtTemporaryGitRepository
							named: 'gt-temporary-git-example'.
					aTemporaryRepository
						commitFileNamed: 'example.txt'
						contents: 'example'
						message: 'Example commit'.
					aRepository := aTemporaryRepository repository.
					aLocation := aRepository location.
					self assert: aService isEnabled.
					self assert: (aService repositories includes: aTemporaryRepository).
					self assert: aLocation exists.
					self assert: (IceRepository registry includes: aRepository).
					aTestEnvironment cleanUpAfterTest ] ].
	self assert: aLocation exists not.
	self assert: (IceRepository registry includes: aRepository) not.
	self assert: aTemporaryRepository repository isNil.
	self assert: aService repositories isEmpty.
	^ aTemporaryRepository
]

{ #category : #examples }
GtTemporaryGitRepositoryExamples >> unmanagedRunKeepsRepository [
	<gtExample>
	<return: #GtTemporaryGitRepository>
	| aTestEnvironment aTemporaryRepository aLocation aRepository aService |
	aTestEnvironment := TestExecutionEnvironment new.
	DefaultExecutionEnvironment
		beActiveDuring: [ aTestEnvironment
				beActiveDuring: [ aTestEnvironment disableServicesForUnmanagedExampleRun.
					aService := aTestEnvironment
							findService: GtTemporaryGitRepositoryTestService.
					aTemporaryRepository := GtTemporaryGitRepository
							named: 'gt-temporary-git-example'.
					aTemporaryRepository
						commitFileNamed: 'example.txt'
						contents: 'example'
						message: 'Example commit'.
					aRepository := aTemporaryRepository repository.
					aLocation := aRepository location.
					self assert: aService isEnabled not.
					self assert: aService repositories isEmpty.
					aTestEnvironment cleanUpAfterTest ] ].
	self assert: aLocation exists.
	self assert: (IceRepository registry includes: aRepository).
	aTemporaryRepository finalize.
	self assert: aLocation exists not.
	self assert: (IceRepository registry includes: aRepository) not.
	^ aTemporaryRepository
]
