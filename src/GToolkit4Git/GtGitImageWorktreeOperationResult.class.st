"
I retain completed, skipped and failed phases of an image-worktree operation, including exceptions and partial progress. isSuccess means no failure was recorded; isPartial means both completed and failed phases were recorded. A failed phase can have side effects and no rollback is implied. workspace describes an explicitly selected image; workspaces retains every affected known-layout image, including missing directories and images whose last registration was removed. Registration collections are refreshed after operations where possible; refresh failures are separate records and do not replace operation failures. Inspecting me only reads the recorded result.
"
Class {
	#name : #GtGitImageWorktreeOperationResult,
	#superclass : #Object,
	#instVars : [
		'operation',
		'workspace',
		'records',
		'workspaces'
	],
	#category : #'GToolkit4Git-Model'
}

{ #category : #accessing }
GtGitImageWorktreeOperationResult >> addWorkspace: aWorkspace [
	(self workspaces anySatisfy: [ :each | each directory = aWorkspace directory. ])
		ifFalse: [ self workspaces add: aWorkspace. ].
]

{ #category : #accessing }
GtGitImageWorktreeOperationResult >> allWorkspaces [
	^ self workspaces.
]

{ #category : #accessing }
GtGitImageWorktreeOperationResult >> completed [
	^ records select: [ :each | (each at: #status) = #completed. ].
]

{ #category : #accessing }
GtGitImageWorktreeOperationResult >> failed [
	^ records select: [ :each | (each at: #status) = #failed. ].
]

{ #category : #views }
GtGitImageWorktreeOperationResult >> gtOperationFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Operation';
		priority: 5;
		question: 'What completed, what failed and what was skipped?';
		items: [ records. ];
		column: 'Repository' text: [ :each | self repositoryPathForRecord: each. ];
		column: 'Phase' text: [ :each | each at: #phase. ];
		column: 'Status' text: [ :each | each at: #status. ];
		column: 'Details' text: [ :each | each at: #value. ];
		send: [ :each | each at: #value. ].
]

{ #category : #views }
GtGitImageWorktreeOperationResult >> gtWorkspacesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Workspaces';
		priority: 10;
		question: 'Which image workspaces were affected, including missing images and removed registrations?';
		items: [ self workspaces. ];
		column: 'Image' text: [ :each | each directory fullName. ];
		column: 'Exists' text: #exists;
		column: 'Registrations remaining' text: [ :each | each worktrees size. ].
]

{ #category : #initialization }
GtGitImageWorktreeOperationResult >> initialize [
	super initialize.
	records := OrderedCollection new.
]

{ #category : #testing }
GtGitImageWorktreeOperationResult >> isPartial [
	^ self failed isNotEmpty and: [ self completed isNotEmpty. ].
]

{ #category : #testing }
GtGitImageWorktreeOperationResult >> isSuccess [
	^ self failed isEmpty.
]

{ #category : #accessing }
GtGitImageWorktreeOperationResult >> operation [
	^ operation.
]

{ #category : #accessing }
GtGitImageWorktreeOperationResult >> operation: anObject [
	operation := anObject.
]

{ #category : #recording }
GtGitImageWorktreeOperationResult >> record: anEntry phase: aPhase status: aStatus value: anObject [
	records
		add: (Dictionary new
				at: #entry put: anEntry;
				at: #phase put: aPhase;
				at: #status put: aStatus;
				at: #value put: anObject;
				yourself).
]

{ #category : #recording }
GtGitImageWorktreeOperationResult >> recordRepositoryPath: aPath phase: aPhase status: aStatus value: anObject [
	records
		add: (Dictionary new
				at: #entry put: nil;
				at: #repositoryPath put: aPath;
				at: #phase put: aPhase;
				at: #status put: aStatus;
				at: #value put: anObject;
				yourself).
]

{ #category : #accessing }
GtGitImageWorktreeOperationResult >> records [
	^ records.
]

{ #category : #private }
GtGitImageWorktreeOperationResult >> repositoryPathForRecord: record [
	^ record
		at: #repositoryPath
		ifAbsent: [ (record at: #entry)
				ifNil: [ 'Operation'. ]
				ifNotNil: [ :entry | entry repositoryPath. ]. ].
]

{ #category : #accessing }
GtGitImageWorktreeOperationResult >> skipped [
	^ records select: [ :each | (each at: #status) = #skipped. ].
]

{ #category : #accessing }
GtGitImageWorktreeOperationResult >> workspace [
	^ workspace.
]

{ #category : #accessing }
GtGitImageWorktreeOperationResult >> workspace: anObject [
	workspace := anObject.
	anObject ifNotNil: [ self addWorkspace: anObject. ].
]

{ #category : #accessing }
GtGitImageWorktreeOperationResult >> workspaces [
	^ workspaces
		ifNil: [ workspaces := workspace
					ifNil: [ OrderedCollection new. ]
					ifNotNil: [ OrderedCollection with: workspace. ]. ].
]
