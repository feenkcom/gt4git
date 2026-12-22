Class {
	#name : #GtGitRepositoryOwnershipExamples,
	#superclass : #Object,
	#instVars : [
		'packages',
		'remotes'
	],
	#category : #'GToolkit4Git-Examples'
}

{ #category : #examples }
GtGitRepositoryOwnershipExamples >> classSideMethodOwnership [
	<gtExample>
	| method record |
	method := GtGitRepositoryRegistryHistory class >> #instance.
	record := self historyOnlyOwnership.
	self
		assert: (method
				isInAvailableGitRepositoryOwnedBy: 'feenkcom'
				repositories: #()
				historyRecords: {record}).
	self
		assert: (method
				isInAvailableGitRepositoryOwnedBy: 'other'
				repositories: #()
				historyRecords: {record}) not.
	^ method
]

{ #category : #examples }
GtGitRepositoryOwnershipExamples >> extensionMethodOwnership [
	<gtExample>
	| method record |
	method := CompiledMethod >> #isInAvailableGitRepositoryOwnedBy:.
	self assert: method isExtension.
	self assert: method package ~= method methodClass package.
	record := self historyOnlyOwnership.
	self
		assert: (method
				isInAvailableGitRepositoryOwnedBy: 'feenkcom'
				repositories: #()
				historyRecords: {record}).
	record packages
		removeAll;
		add: method methodClass package name.
	self
		assert: (method
				isInAvailableGitRepositoryOwnedBy: 'feenkcom'
				repositories: #()
				historyRecords: {record}) not.
	^ method
]

{ #category : #examples }
GtGitRepositoryOwnershipExamples >> historyOnlyOwnership [
	<gtExample>
	| record method |
	record := self historyWithOwner: 'feenkcom'.
	record packages add: self class package name asString.
	method := self method.
	self
		assert: (method
				isInAvailableGitRepositoryOwnedBy: 'feenkcom'
				repositories: #()
				historyRecords: {record}).
	self
		assert: (method
				isInAvailableGitRepositoryOwnedBy: 'other'
				repositories: #()
				historyRecords: {record}) not.
	^ record
]

{ #category : #fixtures }
GtGitRepositoryOwnershipExamples >> historyWithOwner: anOwner [
	^ GtGitRepositoryHistoryRecord new
		name: 'ownership-example';
		originUrl: 'https://github.com/' , anOwner , '/example.git';
		yourself
]

{ #category : #fixtures }
GtGitRepositoryOwnershipExamples >> includesPackageNamed: aName [
	^ packages includesSameContentAs: aName
]

{ #category : #examples }
GtGitRepositoryOwnershipExamples >> liveRegistrationPrecedesHistory [
	<gtExample>
	| record repository method |
	record := self historyOnlyOwnership.
	repository := self repositoryWithOwner: 'other'.
	method := self method.
	self
		assert: (method
				isInAvailableGitRepositoryOwnedBy: 'feenkcom'
				repositories: {repository}
				historyRecords: {record}) not.
	self
		assert: (method
				isInAvailableGitRepositoryOwnedBy: 'other'
				repositories: {repository}
				historyRecords: {record}).
	^ repository
]

{ #category : #examples }
GtGitRepositoryOwnershipExamples >> liveRegistrationWithoutOwner [
	<gtExample>
	| record repository |
	record := self historyOnlyOwnership.
	repository := self repositoryWithOwner: 'feenkcom'.
	remotes := {IceRemote new}.
	self
		assert: (self method
				isInAvailableGitRepositoryOwnedBy: 'feenkcom'
				repositories: {repository}
				historyRecords: {record}) not.
	^ repository
]

{ #category : #examples }
GtGitRepositoryOwnershipExamples >> liveRepositoryOwnership [
	<gtExample>
	| repository method |
	repository := self repositoryWithOwner: 'feenkcom'.
	method := self method.
	self
		assert: (method
				isInAvailableGitRepositoryOwnedBy: 'feenkcom'
				repositories: {repository}
				historyRecords: #()).
	self
		assert: (method
				isInAvailableGitRepositoryOwnedBy: 'other'
				repositories: {repository}
				historyRecords: #()) not.
	^ repository
]

{ #category : #examples }
GtGitRepositoryOwnershipExamples >> malformedHistoryOrigins [
	<gtExample>
	| record |
	record := self historyOnlyOwnership.
	{'https://'.
		'not a remote'.
		''}
		do: [ :url | 
			record originUrl: url.
			self
				assert: (self method
						isInAvailableGitRepositoryOwnedBy: 'feenkcom'
						repositories: #()
						historyRecords: {record}) not ].
	^ record
]

{ #category : #fixtures }
GtGitRepositoryOwnershipExamples >> method [
	^ self class >> #method
]

{ #category : #examples }
GtGitRepositoryOwnershipExamples >> missingHistoryMetadata [
	<gtExample>
	| record method |
	record := GtGitRepositoryHistoryRecord new
			name: 'missing-metadata';
			yourself.
	record packages add: self class package name.
	method := self method.
	self
		assert: (method
				isInAvailableGitRepositoryOwnedBy: 'feenkcom'
				repositories: #()
				historyRecords: #()) not.
	self
		assert: (method
				isInAvailableGitRepositoryOwnedBy: 'feenkcom'
				repositories: #()
				historyRecords: {record}) not.
	record originUrl: 'not a remote'.
	self
		assert: (method
				isInAvailableGitRepositoryOwnedBy: 'feenkcom'
				repositories: #()
				historyRecords: {record}) not.
	^ record
]

{ #category : #fixtures }
GtGitRepositoryOwnershipExamples >> remotes [
	^ remotes
]

{ #category : #fixtures }
GtGitRepositoryOwnershipExamples >> repositoryWithOwner: anOwner [
	packages := {self class package name}.
	remotes := {IceGitRemote url: 'https://github.com/' , anOwner , '/example.git'}.
	^ self
]

{ #category : #examples }
GtGitRepositoryOwnershipExamples >> supportedHistoryOrigins [
	<gtExample>
	| record |
	record := self historyOnlyOwnership.
	{'https://github.com/feenkcom/example.git'.
		'git@github.com:feenkcom/example.git'.
		'ssh://git@github.com/feenkcom/example.git'}
		do: [ :url | 
			record originUrl: url.
			self
				assert: (self method
						isInAvailableGitRepositoryOwnedBy: 'feenkcom'
						repositories: #()
						historyRecords: {record}) ].
	record originUrl: 'file:///tmp/feenkcom/example.git'.
	self
		assert: (self method
				isInAvailableGitRepositoryOwnedBy: 'feenkcom'
				repositories: #()
				historyRecords: {record}) not.
	^ record
]

{ #category : #examples }
GtGitRepositoryOwnershipExamples >> symbolPackageInHistory [
	<gtExample>
	| record |
	record := self historyWithOwner: 'feenkcom'.
	record packages add: self class package name asSymbol.
	self
		assert: (self method
				isInAvailableGitRepositoryOwnedBy: 'feenkcom'
				repositories: #()
				historyRecords: {record}).
	^ record
]

{ #category : #examples }
GtGitRepositoryOwnershipExamples >> unrelatedHistoryPackage [
	<gtExample>
	| record |
	record := self historyWithOwner: 'feenkcom'.
	record packages add: 'Unrelated-Ownership-Example'.
	self
		assert: (self method
				isInAvailableGitRepositoryOwnedBy: 'feenkcom'
				repositories: #()
				historyRecords: {record}) not.
	^ record
]

{ #category : #examples }
GtGitRepositoryOwnershipExamples >> unrelatedLiveRepositoryAllowsHistory [
	<gtExample>
	| repository record |
	record := self historyOnlyOwnership.
	repository := self repositoryWithOwner: 'other'.
	packages := {'Unrelated-Ownership-Example'}.
	self
		assert: (self method
				isInAvailableGitRepositoryOwnedBy: 'feenkcom'
				repositories: {repository}
				historyRecords: {record}).
	^ repository
]
