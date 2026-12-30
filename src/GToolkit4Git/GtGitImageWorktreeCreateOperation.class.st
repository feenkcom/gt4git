"
I collect an explicit destination and inherited cache/manifest settings for creating image worktrees. Bootstrap and Force start false. Opening is read-only; confirmation captures independent configuration for the existing native asynchronous backend, preserving locking, ownership and per-entry partial results.
"
Class {
	#name : #GtGitImageWorktreeCreateOperation,
	#superclass : #GtGitImageWorktreeOperation,
	#category : #'GToolkit4Git-Model'
}

{ #category : #accessing }
GtGitImageWorktreeCreateOperation >> forceDescription [
	<magritteDescription>
	^ super forceDescription
		label: 'Discard uncommitted checkout changes (Force)';
		yourself.
]

{ #category : #accessing }
GtGitImageWorktreeCreateOperation >> gtMagritteFor: aView [
	<gtView>
	^ aView explicit
		title: 'Configure';
		priority: 1;
		question: 'Which destination, manifest, bootstrap behavior and explicit Force setting are confirmed before creating image worktrees?';
		stencil: [ self contextualFormElement margin: (BlInsets all: 10). ].
]

{ #category : #accessing }
GtGitImageWorktreeCreateOperation >> imagePathDescription [
	<magritteDescription>
	^ super imagePathDescription
		label: 'Destination image directory';
		yourself.
]

{ #category : #accessing }
GtGitImageWorktreeCreateOperation >> magritteAcceptAction [
	<magritteActionDescription>
	^ super magritteAcceptAction
		label: 'Create image worktrees';
		action: (GtMagritteAction new
				beInUIProcess;
				action: [ :model :button :memento :description | 
					[ model validateCreationMemento: memento.
					memento commit.
					model startFrom: button. ]
						on: MAValidationError
						do: [ :error | button phlow spawnObject: error. ]. ]);
		yourself.
]

{ #category : #accessing }
GtGitImageWorktreeCreateOperation >> validateCreationMemento: aMemento [
	self validateConfigurationMemento: aMemento.
]
