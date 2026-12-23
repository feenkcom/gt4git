Class {
	#name : #BaselineOfGToolkit4Git,
	#superclass : #BaselineOf,
	#category : #BaselineOfGToolkit4Git
}

{ #category : #baseline }
BaselineOfGToolkit4Git >> baseline: spec [
	<baseline>
	spec for: #'common' do: [
		spec
			baseline: 'Brick' with: [
				spec repository: 'github://feenkcom/Brick:v0.9.233/src' ].
		spec
			baseline: 'IcebergGitCli' with: [
				spec repository: 'github://feenkcom/iceberg-git-cli:v0.6.213/src' ].
		spec
			baseline: 'GToolkitFileUtility' with: [
				spec repository: 'github://feenkcom/gtoolkit-utility:v0.9.87/src' ].

		spec package: 'GToolkit4Git' with: [
			spec requires: #(#Brick #IcebergGitCli #GToolkitFileUtility) ].
		spec package: 'GToolkit4Git-Lepiter' with: [
			spec requires: #(#GToolkit4Git) ].
		spec package: 'GToolkit4GitDebug' with: [
			spec requires: #(#GToolkit4Git) ].
	]
]
