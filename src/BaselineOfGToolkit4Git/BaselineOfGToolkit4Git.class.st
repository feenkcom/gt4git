Class {
	#name : #BaselineOfGToolkit4Git,
	#superclass : #BaselineOf,
	#category : #BaselineOfGToolkit4Git
}

{ #category : #accessing }
BaselineOfGToolkit4Git >> baseline: spec [
	<baseline>
	spec
		for: #common
		do: [ spec
				baseline: 'Brick'
				with: [ spec repository: 'github://feenkcom/Brick:main/src' ].
			spec
				baseline: 'IcebergGitCli'
				with: [ spec repository: 'github://feenkcom/iceberg-git-cli:main/src' ].
			spec
				baseline: 'GToolkitFileUtility'
				with: [ spec repository: 'github://feenkcom/gtoolkit-utility:main/src' ].
			spec
				package: 'GToolkit4Git'
				with: [ spec requires: #('Brick' 'IcebergGitCli' 'GToolkitFileUtility') ].
			spec
				package: 'GToolkit4Git-Lepiter'
				with: [ spec requires: #('GToolkit4Git') ].
			spec package: 'GToolkit4GitDebug' with: [ spec requires: #('GToolkit4Git') ] ]
]
