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
GtTemporaryGitRepositoryExamples >> managedRunRemovesRepository [
	<gtExample>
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
