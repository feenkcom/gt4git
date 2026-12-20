"
I remove {{gtClass:GtTemporaryGitRepository}} instances created during managed test and example runs. {{gtMethod:GtTemporaryGitRepositoryTestService>>#cleanUpAfterTest}} finalizes registered repositories. Unmanaged runs leave them available for exploration. See {{gtClass:GtTemporaryGitRepositoryExamples}}.
"
Class {
	#name : #GtTemporaryGitRepositoryTestService,
	#superclass : #TestExecutionService,
	#instVars : [
		'repositories',
		'mutex'
	],
	#category : #'GToolkit4Git-Temporary'
}

{ #category : #cleanup }
GtTemporaryGitRepositoryTestService >> cleanUpAfterTest [
	| someRepositories |
	super cleanUpAfterTest.
	someRepositories := mutex
			critical: [ | aCollection |
				aCollection := repositories.
				repositories := OrderedCollection new.
				aCollection ].
	someRepositories do: [ :each | each finalize ]
]

{ #category : #initialization }
GtTemporaryGitRepositoryTestService >> initialize [
	super initialize.
	mutex := Mutex new.
	repositories := OrderedCollection new
]

{ #category : #accessing }
GtTemporaryGitRepositoryTestService >> register: aTemporaryGitRepository [
	self isEnabled ifFalse: [ ^ self ].
	mutex critical: [ repositories add: aTemporaryGitRepository ]
]

{ #category : #accessing }
GtTemporaryGitRepositoryTestService >> repositories [
	^ mutex critical: [ repositories copy ]
]
