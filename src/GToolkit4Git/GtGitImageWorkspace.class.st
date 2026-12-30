Class {
	#name : #GtGitImageWorkspace,
	#superclass : #Object,
	#traits : 'TGtGitImageWorktreeContext',
	#classTraits : 'TGtGitImageWorktreeContext classTrait',
	#instVars : [
		'directory',
		'worktrees'
	],
	#category : #'GToolkit4Git-Model'
}

{ #category : #accessing }
GtGitImageWorkspace >> contextualOperationSymbols [
	^ #(attach releaseBootstrap generate removeImage).
]

{ #category : #accessing }
GtGitImageWorkspace >> currentWorktrees [
	manager ifNil: [ ^ self worktrees. ].
	^ manager registrations
		select: [ :each | 
			each workspaceDirectory notNil
				and: [ (manager normalizedDirectory: each workspaceDirectory)
						= (manager normalizedDirectory: self gitrepsDirectory). ]. ].
]

{ #category : #accessing }
GtGitImageWorkspace >> directory [
	^ directory.
]

{ #category : #accessing }
GtGitImageWorkspace >> directory: anObject [
	directory := anObject.
]

{ #category : #testing }
GtGitImageWorkspace >> exists [
	^ directory isDirectory.
]

{ #category : #accessing }
GtGitImageWorkspace >> gitrepsDirectory [
	^ directory / 'gitreps'.
]

{ #category : #'gt - actions' }
GtGitImageWorkspace >> gtActionAttachFor: anAction [
	<gtAction>
	^ anAction button
		label: 'Attach image branches';
		priority: 3;
		tooltip: 'Review every manifest entry and intended image-branch transition';
		action: [ :button | self openOperation: #attach from: button. ].
]

{ #category : #'gt-actions' }
GtGitImageWorkspace >> gtActionGenerateManifestFor: anAction [
	<gtAction>
	^ anAction button
		label: 'Generate manifest';
		priority: 5;
		tooltip: 'Generate from this image''s gitreps, preserving refs and aliases from the editable base manifest';
		action: [ :button | self openOperation: #generate from: button. ].
]

{ #category : #'gt - actions' }
GtGitImageWorkspace >> gtActionReleaseBootstrapFor: anAction [
	<gtAction>
	^ anAction button
		label: 'Release bootstrap branches';
		priority: 4;
		tooltip: 'Review every manifest entry before detaching configured bootstrap branches at current commits';
		action: [ :button | self openOperation: #releaseBootstrap from: button. ].
]

{ #category : #views }
GtGitImageWorkspace >> gtWorktreesFor: aView [
	<gtView>
	| view |
	view := aView columnedList
			title: 'Worktrees';
			priority: 5;
			question: 'Which current repositories and branches are registered for this image?';
			items: [ self currentWorktrees. ];
			column: 'Repository' text: #repositoryPath;
			column: 'Branch' text: #branchDescription;
			column: 'Checkout exists' text: #exists;
			send: #yourself.
	manager ifNotNil: [ manager addContextualOperationsTo: view. ].
	^ self withManagerUpdates: view.
]

{ #category : #accessing }
GtGitImageWorkspace >> imageBranch [
	^ 'gt-images/' , directory basename.
]

{ #category : #'contextual operations' }
GtGitImageWorkspace >> prefillOperationRequest: aRequest [
	aRequest
		imagePath: directory fullName;
		sourcePath: directory fullName.
	aRequest operation = #generate
		ifTrue: [ aRequest
				sourcePath: (directory / 'gitreps') fullName;
				basePath: manager defaultManifestPath. ].
]

{ #category : #accessing }
GtGitImageWorkspace >> worktrees [
	^ worktrees.
]

{ #category : #accessing }
GtGitImageWorkspace >> worktrees: anObject [
	worktrees := anObject.
]
