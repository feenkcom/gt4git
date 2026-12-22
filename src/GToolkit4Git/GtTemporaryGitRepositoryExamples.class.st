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
GtTemporaryGitRepositoryExamples >> deleteAllWithRetriesRemovesDirectory [
	<gtExample>
	<return: #FileReference>
	| aDirectory |
	aDirectory := FileLocator temp asFileReference
			/ ('gt-delete-retries-' , UUID new asString).
	(aDirectory / 'nested' / 'file.txt') ensureCreateFile.
	self assert: aDirectory exists description: [ 'The directory does not exist: ' , aDirectory fullName ].
	aDirectory gtDeleteAllWithRetries.
	self assert: aDirectory exists not description: [ 'The directory still exists: ' , aDirectory fullName ].
	aDirectory gtDeleteAllWithRetries.
	self assert: aDirectory exists not description: [ 'The directory still exists: ' , aDirectory fullName ].
	^ aDirectory
]

{ #category : #examples }
GtTemporaryGitRepositoryExamples >> finalizeTerminatesGitFileReaders [
	<gtExample>
	<return: #GtTemporaryGitRepository>
	| aTemporaryRepository aRepository aLocation aReader aProcess |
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
	aProcess := aReader gtExternalProcess.
	self assert: aProcess notNil description: [ 'The reader has no git process before finalization' ].
	self assert: aProcess isRunning description: [ 'The git process is not running before finalization' ].
	aTemporaryRepository finalize.
	self assert: aReader gtExternalProcess isNil description: [ 'The reader still references its git process after finalization' ].
	self assert: aProcess isRunning not description: [ 'The git process is still running after finalization' ].
	self assert: aLocation exists not description: [ 'The repository directory still exists: ' , aLocation fullName ].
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
					self
						assert: aService isEnabled
						description: [ 'The test service is not enabled in a managed run' ].
					self
						assert: (aService repositories includes: aTemporaryRepository)
						description: [ 'The test service does not hold the temporary repository' ].
					self
						assert: aLocation exists
						description: [ 'The repository directory does not exist: ' , aLocation fullName ].
					self
						assert: (IceRepository registry includes: aRepository)
						description: [ 'The repository is not registered in Iceberg' ].
					aTestEnvironment cleanUpAfterTest ] ].
	self
		assert: aLocation exists not
		description: [ 'The repository directory still exists: ' , aLocation fullName ].
	self
		assert: (IceRepository registry includes: aRepository) not
		description: [ 'The repository is still registered in Iceberg' ].
	self
		assert: aTemporaryRepository repository isNil
		description: [ 'The temporary repository still references its repository' ].
	self
		assert: aService repositories isEmpty
		description: [ 'The test service still holds repositories: '
				, aService repositories printString ].
	^ aTemporaryRepository
]

{ #category : #examples }
GtTemporaryGitRepositoryExamples >> managedRunRemovesRepositoryWithLiveReader [
	<gtExample>
	<return: #GtTemporaryGitRepository>
	| aTestEnvironment aTemporaryRepository aLocation |
	aTestEnvironment := TestExecutionEnvironment new.
	DefaultExecutionEnvironment
		beActiveDuring: [ aTestEnvironment
				beActiveDuring: [ aTemporaryRepository := GtTemporaryGitRepository
							named: 'gt-temporary-git-reader-example'.
					aTemporaryRepository
						commitFileNamed: 'example.txt'
						contents: 'example'
						message: 'Example commit'.
					aTemporaryRepository repository headCommit fileSystem / 'example.txt'
						readStreamDo: [ :aStream | aStream upToEnd ].
					aLocation := aTemporaryRepository repository location.
					aTestEnvironment cleanUpAfterTest ] ].
	self
		assert: aLocation exists not
		description: [ 'The repository directory still exists: ' , aLocation fullName ].
	self
		assert: aLocation parent exists not
		description: [ 'The temporary directory still exists: ' , aLocation parent fullName ].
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
					self assert: aService isEnabled not description: [ 'The test service is enabled in an unmanaged run' ].
					self assert: aService repositories isEmpty description: [ 'The test service still holds repositories: ' , aService repositories printString ].
					aTestEnvironment cleanUpAfterTest ] ].
	self assert: aLocation exists description: [ 'The repository directory does not exist: ' , aLocation fullName ].
	self assert: (IceRepository registry includes: aRepository) description: [ 'The repository is not registered in Iceberg' ].
	aTemporaryRepository finalize.
	self assert: aLocation exists not description: [ 'The repository directory still exists: ' , aLocation fullName ].
	self assert: (IceRepository registry includes: aRepository) not description: [ 'The repository is still registered in Iceberg' ].
	^ aTemporaryRepository
]
