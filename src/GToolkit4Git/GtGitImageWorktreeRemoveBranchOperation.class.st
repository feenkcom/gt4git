"
I confirm removal of explicitly selected repository scopes for one reviewed branch. Every affected registration path, including missing paths, is captured and revalidated along with the shared branch tip before execution under the backend lock. Empty repository selection never means all.
"
Class {
	#name : #GtGitImageWorktreeRemoveBranchOperation,
	#superclass : #GtGitImageWorktreeRemoveOperation,
	#instVars : [
		'reviewedBranch',
		'reviewedCache'
	],
	#category : #'GToolkit4Git-Model'
}

{ #category : #magritte }
GtGitImageWorktreeRemoveBranchOperation >> branchDescription [
	<magritteDescription>
	^ super branchDescription
		beReadOnly;
		yourself.
]

{ #category : #private }
GtGitImageWorktreeRemoveBranchOperation >> copyForExecution [
	| copy |
	copy := super copyForExecution.
	copy detachReviewedScope.
	^ copy.
]

{ #category : #private }
GtGitImageWorktreeRemoveBranchOperation >> detachReviewedScope [
	reviewedTargets := GtGitImageWorktreeBranchRemovalTarget new
			copyScopeValue: reviewedTargets.
	reviewedBranch := reviewedBranch copy.
	reviewedCache := reviewedCache copy.
]

{ #category : #execution }
GtGitImageWorktreeRemoveBranchOperation >> dispatch [
	| targetManager selected paths |
	targetManager := self configuredManager.
	branch = reviewedBranch
		ifFalse: [ self error: 'Removal branch changed; reopen the request.'. ].
	(targetManager normalizedDirectory: targetManager cacheDirectory)
		= (targetManager normalizedDirectory: reviewedCache)
		ifFalse: [ self error: 'Branch removal cache changed; reopen the request.'. ].
	selected := targets select: #selected.
	selected
		ifEmpty: [ self error: 'Select at least one reviewed repository; nothing was removed.'. ].
	selected
		do: [ :each | 
			(reviewedTargets includes: each identity)
				ifFalse: [ self error: 'Branch removal scope broadened; reopen the request.'. ].
			each validateWith: targetManager branch: branch. ].
	paths := selected collect: #repositoryPath.
	paths asSet size = paths size
		ifFalse: [ self error: 'Duplicate branch-removal repository selection.'. ].
	^ targetManager
		withCacheLockDo: [ branch = reviewedBranch
				ifFalse: [ self error: 'Removal branch changed; reopen the request.'. ].
			selected do: [ :each | each validateWith: targetManager branch: branch. ].
			targetManager
				removeBranch: branch
				repositories: paths
				force: force
				deleteBranches: deleteBranches. ].
]

{ #category : #accessing }
GtGitImageWorktreeRemoveBranchOperation >> fields [
	^ #(cachePath branch force deleteBranches).
]

{ #category : #'gt-views' }
GtGitImageWorktreeRemoveBranchOperation >> gtMagritteFor: aView [
	<gtView>
	^ (super gtMagritteFor: aView)
		question: 'Which branch-wide repository scopes, Force and optional shared branch deletion are confirmed?'.
]

{ #category : #'gt-views' }
GtGitImageWorktreeRemoveBranchOperation >> gtTargetsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Branch removal targets';
		priority: 2;
		withHorizontalScrolling;
		question: 'Which selected repository scopes include every existing and missing path to remove?';
		items: [ targets flatCollect: #pathRows. ];
		column: 'Remove repository'
			stencil: [ :row | 
				row third
					ifTrue: [ BrCheckbox new
							aptitude: BrGlamorousCheckboxAptitude new;
							checked: row first selected;
							enabled: row first isReady;
							whenCheckedDo: [ row first selected: true. ];
							whenUncheckedDo: [ row first selected: false. ];
							yourself. ]
					ifFalse: [ BrLabel new
							aptitude: BrGlamorousLabelAptitude new;
							text: '(same repository)';
							yourself. ]. ]
			width: 140;
		column: 'Repository'
			text: [ :row | row first repositoryPath. ]
			width: 140;
		column: 'Exact reviewed checkout'
			text: [ :row | row second first. ]
			width: 650;
		column: 'Exists'
			text: [ :row | row second fifth. ]
			width: 70;
		column: 'Shared branch tip'
			text: [ :row | row first reviewedTip ifNil: [ ''. ]. ]
			width: 280;
		column: 'Unavailable reason'
			text: [ :row | row first unavailableReason ifNil: [ ''. ]. ]
			width: 450;
		send: #first.
]

{ #category : #magritte }
GtGitImageWorktreeRemoveBranchOperation >> magritteAcceptAction [
	<magritteActionDescription>
	^ super magritteAcceptAction
		label: 'Remove selected branch worktrees';
		yourself.
]

{ #category : #accessing }
GtGitImageWorktreeRemoveBranchOperation >> sourceContext: anObject [
	(anObject isKindOf: GtGitImageWorktreeBranch)
		ifFalse: [ self error: 'Branch removal requires an inspected branch.'. ].
	sourceContext := anObject.
	reviewedBranch := anObject branch copy.
	(reviewedBranch beginsWith: 'refs/heads/')
		ifTrue: [ reviewedBranch := reviewedBranch allButFirst: 11. ].
	reviewedCache := manager cacheDirectory fullName copy.
	targets := (anObject currentRegistrations groupedBy: #repositoryPath) values
			collect: [ :each | 
				GtGitImageWorktreeBranchRemovalTarget new
					initializeFrom: each first
					manager: manager
					branch: reviewedBranch. ].
	targets := targets sorted: [ :a :b | a repositoryPath < b repositoryPath. ].
	reviewedTargets := GtGitImageWorktreeBranchRemovalTarget new
			copyScopeValue: (targets collect: #identity).
]
