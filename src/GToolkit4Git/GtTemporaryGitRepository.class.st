"
I hold an Iceberg repository created in a {{gtClass:GtTemporaryDirectory}} for use in examples and similar code. I free the libgit2 handle of the repository before the directory is removed, which Windows requires. During managed tests and examples, {{gtClass:GtTemporaryGitRepositoryTestService}} finalizes me after the run. Outside managed runs, object finalization does it when I become unreachable, so keep me reachable from the object an example returns. See {{gtClass:GtTemporaryGitRepositoryExamples}}.
"
Class {
	#name : #GtTemporaryGitRepository,
	#superclass : #Object,
	#instVars : [
		'directory',
		'repository'
	],
	#category : #'GToolkit4Git-Temporary'
}

{ #category : #'instance creation' }
GtTemporaryGitRepository class >> named: aRepositoryName [
	^ self new
		createNewRepositoryNamed: aRepositoryName;
		yourself
]

{ #category : #registration }
GtTemporaryGitRepository class >> registerInCurrentExecutionEnvironment: aTemporaryGitRepository [
	GtTemporaryGitRepositoryTestService
		serviceDo: [ :aService | aService register: aTemporaryGitRepository ]
		ifAbsent: [ ^ self ]
]

{ #category : #committing }
GtTemporaryGitRepository >> commitFileNamed: aFileName contents: aString message: aMessage [
	<return: #IceCommit>
	| file workingCopy |
	file := repository location / aFileName.
	file
		writeStreamDo: [ :out | 
			(ZnNewLineWriterStream on: out)
				<< aString;
				cr ].
	repository addFileToIndex: file basename.
	workingCopy := repository workingCopy.
	workingCopy
		commitChanges: workingCopy diffToReferenceCommit
		withMessage: aMessage
		force: true.
	^ repository headCommit
]

{ #category : #initialization }
GtTemporaryGitRepository >> createNewRepositoryNamed: aRepositoryName [
	self
		assert: [ repository isNil ]
		description: [ 'Repository can be created only once' ].
	directory := FileReference
			newTempFilePrefix: 'gt-temporary-git-'
			suffix: '-repository'.
	directory ensureCreateDirectory.
	repository := GtIceRepositoryCreator new
			location: directory / aRepositoryName;
			createNewRepositoryNamed: aRepositoryName.
	IceRepository registerRepository: repository.
	self class finalizationRegistry add: self.
	self class registerInCurrentExecutionEnvironment: self
]

{ #category : #accessing }
GtTemporaryGitRepository >> directory [
	<return: #FileReference>
	^ directory
]

{ #category : #finalization }
GtTemporaryGitRepository >> finalize [
	| aRepository aDirectory |
	aRepository := repository.
	aDirectory := directory.
	repository := nil.
	directory := nil.
	aRepository
		ifNotNil: [ [ aRepository forget.
			(aRepository respondsTo: #gtTerminateFileReaders)
				ifTrue: [ aRepository gtTerminateFileReaders ] ]
				on: Error
				do: [ :anException | 
					GtSystemUtility
						reportCatchedException: anException
						named: ('{1}' format: {GtTemporaryGitRepository >> #finalize}) ] ].
	aDirectory
		ifNotNil: [ [ aDirectory gtDeleteAllWithRetries ]
				on: Error
				do: [ :anException | 
					GtSystemUtility
						reportCatchedException: anException
						named: ('{1}' format: {GtTemporaryGitRepository >> #finalize}) ] ].
	super finalize
]

{ #category : #accessing }
GtTemporaryGitRepository >> repository [
	<return: #IceRepository>
	^ repository
]
