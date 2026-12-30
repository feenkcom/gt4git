Class {
	#name : #GtGitImageWorktreePullResult,
	#superclass : #GtGitImageWorktreeOperationResult,
	#instVars : [
		'outcomes'
	],
	#category : #'GToolkit4Git-Model'
}

{ #category : #'pull operations' }
GtGitImageWorktreePullResult >> addTarget: aTarget status: aStatus value: anObject [
	outcomes
		add: {aTarget.
				aStatus.
				anObject}.
	self
		recordRepositoryPath: aTarget registration repositoryPath
		phase: self integrationPhase
		status: aStatus
		value: anObject.
	(anObject isKindOf: GtGitImageWorktreeOperationResult)
		ifTrue: [ anObject workspaces do: [ :workspace | self addWorkspace: workspace. ]. ].
]

{ #category : #accessing }
GtGitImageWorktreePullResult >> allWorkspaces [
	^ (super allWorkspaces
		, (outcomes
				flatCollect: [ :each | 
					(each third isKindOf: GtGitImageWorktreeOperationResult)
						ifTrue: [ each third allWorkspaces. ]
						ifFalse: [ #(). ]. ])) asIdentitySet asArray.
]

{ #category : #views }
GtGitImageWorktreePullResult >> gtTargetsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Pull outcomes';
		priority: 1;
		question: 'Which checkouts completed or failed, and which selected checkouts were not run?';
		items: [ outcomes. ];
		column: 'Repository'
			text: [ :each | each first registration repositoryPath. ];
		column: 'Checkout'
			text: [ :each | each first registration checkoutDirectory fullName. ];
		column: 'Fetch origin' text: [ :each | each first originUrl ifNil: [ ''. ]. ];
		column: 'Destination'
			text: [ :each | each first integrationRef ifNil: [ ''. ]. ];
		column: 'Status' text: #second;
		column: 'Details' text: #third;
		send: #third.
]

{ #category : #initialization }
GtGitImageWorktreePullResult >> initialize [
	super initialize.
	outcomes := OrderedCollection new.
]

{ #category : #'integration operations' }
GtGitImageWorktreePullResult >> integrationPhase [
	^ #pull.
]

{ #category : #testing }
GtGitImageWorktreePullResult >> isPartial [
	^ super isPartial
		or: [ outcomes
				anySatisfy: [ :each | 
					(each third isKindOf: GtGitImageWorktreeOperationResult)
						and: [ each third isPartial. ]. ]. ].
]

{ #category : #accessing }
GtGitImageWorktreePullResult >> outcomes [
	^ outcomes.
]
