Class {
	#name : #BaselineOfGtGitImageWorktreeManifestExamples,
	#superclass : #BaselineOf,
	#category : #'GToolkit4Git-Examples'
}

{ #category : #baseline }
BaselineOfGtGitImageWorktreeManifestExamples >> baseline: spec [
	<baseline>
	spec
		for: #common
		do: [ spec
				baseline: 'ManifestSource'
				with: [ spec repository: 'github://gt-worktree-examples/manifest-source:v2/src'. ].
			spec
				baseline: 'ManifestSourceOtherPackages'
				with: [ spec repository: 'github://gt-worktree-examples/manifest-source:v2/other'. ]. ].
	spec
		for: #gtGitImageWorktreeInactivePlatform
		do: [ spec
				baseline: 'ManifestSource'
				with: [ spec repository: 'github://gt-worktree-examples/manifest-source:v1/src'. ]. ].
]
