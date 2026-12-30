"
I configure explicit manifest generation from an Iceberg checkout root or image. Opening my form is read-only. Source, output and optional base are captured by the native asynchronous operation; existing backend validation and atomic publication remain in charge.
"
Class {
	#name : #GtGitImageWorktreeGenerateOperation,
	#superclass : #GtGitImageWorktreeOperation,
	#category : #'GToolkit4Git-Model'
}

{ #category : #magritte }
GtGitImageWorktreeGenerateOperation >> basePathDescription [
	<magritteDescription>
	^ self
		stringDescription: #basePath
		label: 'Base manifest (optional; preserves build refs and aliases)'
		priority: 3.
]

{ #category : #'gt-views' }
GtGitImageWorktreeGenerateOperation >> gtMagritteFor: aView [
	<gtView>
	^ aView explicit
		title: 'Configure';
		priority: 1;
		question: 'Which source checkouts, output manifest and optional base refs and aliases will be used when Generate manifest is pressed?';
		stencil: [ self asGtMagritteViewModel asElement margin: (BlInsets all: 10). ].
]

{ #category : #magritte }
GtGitImageWorktreeGenerateOperation >> magritteAcceptAction [
	<magritteActionDescription>
	^ super magritteAcceptAction
		label: 'Generate manifest';
		action: (GtMagritteAction new
				beInUIProcess;
				action: [ :model :button :memento :description | 
					[ model validateConfigurationMemento: memento.
					memento commit.
					model startFrom: button. ]
						on: MAValidationError
						do: [ :error | button phlow spawnObject: error. ]. ]);
		yourself.
]
