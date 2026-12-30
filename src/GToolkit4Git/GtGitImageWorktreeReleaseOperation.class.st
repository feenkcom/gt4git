"
I confirm release of every manifest entry's configured bootstrap branch or alias into detached HEAD at its current commit. I reuse frozen manifest review, staged configuration, native jobs and under-lock validation, preserving files, index, branch refs and integration settings.
"
Class {
	#name : #GtGitImageWorktreeReleaseOperation,
	#superclass : #GtGitImageWorktreeAttachOperation,
	#category : #'GToolkit4Git-Model'
}

{ #category : #accessing }
GtGitImageWorktreeReleaseOperation >> destinationFor: entry state: state workspace: workspace [
	reviewError
		ifNotNil: [ ^ (state at: 6) ifEmpty: [ 'Detached HEAD (unchanged: blocked)'. ]. ].
	^ ((self
		transitionFor: entry
		state: state
		workspace: workspace) beginsWith: 'Detach')
		ifTrue: [ 'Detached HEAD at current commit'. ]
		ifFalse: [ (state at: 6) ifEmpty: [ 'Detached HEAD (unchanged)'. ]. ].
]

{ #category : #accessing }
GtGitImageWorktreeReleaseOperation >> gtMagritteFor: aView [
	<gtView>
	^ (super gtMagritteFor: aView)
		question: 'Which exact image, manifest and bootstrap detachments are confirmed before Release?'.
]

{ #category : #accessing }
GtGitImageWorktreeReleaseOperation >> gtTargetsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Release targets';
		priority: 2;
		withHorizontalScrolling;
		question: 'Which reviewed bootstrap branches or aliases will detach at their current commit, and which manifest entries will skip or block?';
		items: [ self targets. ];
		column: 'Repository'
			text: #first
			width: 140;
		column: 'Intended transition'
			text: #sixth
			width: 500;
		column: 'Current branch'
			text: #third
			width: 240;
		column: 'Current commit'
			text: [ :row | row seventh ifNil: [ ''. ]. ]
			width: 300;
		column: 'HEAD after release'
			text: #fourth
			width: 280;
		column: 'Exact checkout'
			text: #second
			width: 500;
		column: 'Build ref'
			text: #fifth
			width: 240;
		column: 'Integration settings'
			text: [ :row | row at: 9. ]
			width: 280.
]

{ #category : #accessing }
GtGitImageWorktreeReleaseOperation >> integrationEffectFor: entry [
	^ 'No integration setting change'.
]

{ #category : #accessing }
GtGitImageWorktreeReleaseOperation >> magritteAcceptAction [
	<magritteActionDescription>
	^ super magritteAcceptAction
		label: 'Release bootstrap branches';
		yourself.
]

{ #category : #accessing }
GtGitImageWorktreeReleaseOperation >> releasesBootstrap [
	^ true.
]

{ #category : #accessing }
GtGitImageWorktreeReleaseOperation >> reviewedRegistrations: registrations forCheckout: checkout [
	^ registrations
		select: [ :each | each checkoutDirectory fullName = checkout fullName. ].
]

{ #category : #accessing }
GtGitImageWorktreeReleaseOperation >> targetImageTipIn: repository with: aManager workspace: workspace [
	^ nil.
]

{ #category : #accessing }
GtGitImageWorktreeReleaseOperation >> transitionFor: entry state: state workspace: workspace [
	| current |
	(state at: 13) ifNotNil: [ :reason | ^ 'Unavailable: ' , reason. ].
	(state at: 5) ifFalse: [ ^ 'Skip: missing or foreign checkout'. ].
	current := state at: 6.
	current = ('refs/heads/' , workspace imageBranch)
		ifTrue: [ ^ 'Skip image branch: ' , current. ].
	(current isNotEmpty
		and: [ current ~= ('refs/heads/' , entry bootstrapBranch)
				and: [ entry bootstrapAlias isEmpty
						or: [ current ~= ('refs/heads/' , entry bootstrapAlias). ]. ]. ])
		ifTrue: [ ^ 'Skip unrelated branch: ' , current. ].
	(state at: 7) ifNil: [ ^ 'Will fail: HEAD has no commit'. ].
	current isEmpty ifTrue: [ ^ 'Skip: already detached at current commit'. ].
	^ 'Detach HEAD at current commit; preserve branch refs and integration settings'.
]

{ #category : #accessing }
GtGitImageWorktreeReleaseOperation >> transitionLabel [
	^ 'Release'.
]

{ #category : #accessing }
GtGitImageWorktreeReleaseOperation >> transitionOperation [
	^ #releaseBootstrap.
]
