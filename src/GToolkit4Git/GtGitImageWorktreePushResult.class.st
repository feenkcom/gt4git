"
I retain each selected checkout's completed or failed push result and the targets not run after a failure. Nested partial progress and affected workspaces remain inspectable; completed pushes are not rolled back.
"
Class {
	#name : #GtGitImageWorktreePushResult,
	#superclass : #GtGitImageWorktreePullResult,
	#category : #'GToolkit4Git-Model'
}

{ #category : #views }
GtGitImageWorktreePushResult >> gtTargetsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Push outcomes';
		priority: 1;
		question: 'Which pushes completed or failed, and which selected checkouts were not run?';
		items: [ outcomes. ];
		column: 'Repository'
			text: [ :each | each first registration repositoryPath. ];
		column: 'Checkout'
			text: [ :each | each first registration checkoutDirectory fullName. ];
		column: 'Push origin' text: [ :each | each first originUrl ifNil: [ ''. ]. ];
		column: 'Destination'
			text: [ :each | each first integrationRef ifNil: [ ''. ]. ];
		column: 'Status' text: #second;
		column: 'Details' text: #third;
		send: #third.
]

{ #category : #'integration operations' }
GtGitImageWorktreePushResult >> integrationPhase [
	^ #push.
]
