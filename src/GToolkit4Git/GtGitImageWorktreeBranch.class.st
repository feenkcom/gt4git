Class {
	#name : #GtGitImageWorktreeBranch,
	#superclass : #Object,
	#traits : 'TGtGitImageWorktreeContext',
	#classTraits : 'TGtGitImageWorktreeContext classTrait',
	#instVars : [
		'branch',
		'registrations'
	],
	#category : #'GToolkit4Git-Model'
}

{ #category : #accessing }
GtGitImageWorktreeBranch >> branch [
	^ branch.
]

{ #category : #accessing }
GtGitImageWorktreeBranch >> branch: aString [
	branch := aString.
]

{ #category : #'integration operations' }
GtGitImageWorktreeBranch >> contextualOperationSymbols [
	^ #(pullOrigin pushOrigin removeBranch).
]

{ #category : #accessing }
GtGitImageWorktreeBranch >> currentRegistrations [
	manager ifNil: [ ^ self registrations. ].
	^ manager registrations select: [ :each | each branch = branch. ].
]

{ #category : #'gt-actions' }
GtGitImageWorktreeBranch >> gtActionRemoveBranchFor: anAction [
	<gtAction>
	^ anAction button
		label: 'Remove branch worktrees';
		priority: 4;
		tooltip: 'Review every affected registration and optional shared branch deletion';
		action: [ :button | self openOperation: #removeBranch from: button. ].
]

{ #category : #'gt - views' }
GtGitImageWorktreeBranch >> gtWorktreesFor: aView [
	<gtView>
	| view |
	view := aView columnedList
			title: 'Worktrees';
			priority: 10;
			question: 'Which current registrations, repositories, checkouts and commits use this branch?';
			items: [ self currentRegistrations. ];
			column: 'Repository' text: #repositoryPath;
			column: 'Checkout' text: [ :each | each checkoutDirectory fullName. ];
			column: 'Commit' text: [ :each | each head ifNil: [ ''. ]. ];
			column: 'Exists' text: #exists;
			column: 'Owned checkout' text: #isOwnedCheckout;
			column: 'Attributes' text: #attributes;
			send: #yourself.
	manager ifNotNil: [ manager addContextualOperationsTo: view. ].
	^ self withManagerUpdates: view.
]

{ #category : #'contextual operations' }
GtGitImageWorktreeBranch >> prefillOperationRequest: aRequest [
	aRequest
		branch: ((branch beginsWith: 'refs/heads/')
				ifTrue: [ branch allButFirst: 11. ]
				ifFalse: [ branch. ]).
]

{ #category : #printing }
GtGitImageWorktreeBranch >> printOn: aStream [
	super printOn: aStream.
	aStream
		nextPutAll: ' (';
		nextPutAll: branch;
		nextPut: $).
]

{ #category : #'pull operations' }
GtGitImageWorktreeBranch >> pullRegistrations [
	^ self currentRegistrations.
]

{ #category : #accessing }
GtGitImageWorktreeBranch >> registrations [
	^ registrations.
]

{ #category : #accessing }
GtGitImageWorktreeBranch >> registrations: aCollection [
	registrations := aCollection asArray.
]
