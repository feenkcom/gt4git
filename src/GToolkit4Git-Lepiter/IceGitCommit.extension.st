Extension { #name : #IceGitCommit }

{ #category : #'*GToolkit4Git-Lepiter' }
IceGitCommit >> gtGitCommitAnnotationBrowseFor: anAction [
	<gtAction>
	^ anAction button
		target: GtGitCommitAnnotationTarget;
		priority: 10;
		label: 'Browse commit';
		icon: BrGlamorousVectorIcons browse;
		menuItemPreview: [ '{1}/{2}' format: {self repository name. self shortId} ];
		menuItemGroup: BrMenuItemGroupConfiguration navigation;
		action: [ :anElement | anElement phlow spawnObject: self ]
]

{ #category : #'*GToolkit4Git-Lepiter' }
IceGitCommit >> gtGitCommitAnnotationCopyIdFor: anAction [
	<gtAction>
	^ anAction button
		target: GtGitCommitAnnotationTarget;
		priority: 20;
		label: 'Copy id';
		icon: BrGlamorousVectorIcons clipboard;
		menuItemPreview: [ '{1}' format: {self id} ];
		menuItemGroup: BrMenuItemGroupConfiguration editing;
		action: [ Clipboard clipboardText: self id ]
]

{ #category : #'*GToolkit4Git-Lepiter' }
IceGitCommit >> gtGitCommitAnnotationCopyLinkFor: anAction [
	<gtAction>
	^ anAction button
		target: GtGitCommitAnnotationTarget;
		priority: 30;
		label: 'Copy lepiter link';
		icon: BrGlamorousVectorIcons clipboard;
		menuItemPreview: [ self gtGitCommitAnnotationLink ];
		menuItemGroup: BrMenuItemGroupConfiguration editing;
		action: [ Clipboard clipboardText: self gtGitCommitAnnotationLink ]
]

{ #category : #'*GToolkit4Git-Lepiter' }
IceGitCommit >> gtGitCommitAnnotationLink [
	^ '\{\{gtGitCommit:{1}|commit={2}\}\}'
		format: {self repository name.
				self shortId}
]

{ #category : #'*GToolkit4Git-Lepiter' }
IceGitCommit >> gtGitRepositoryAnnotationBrowseFor: anAction [
	<gtAction>
	^ anAction button
		target: GtGitCommitAnnotationTarget;
		priority: 9;
		label: 'Browse repository';
		icon: BrGlamorousVectorIcons browse;
		menuItemPreview: [ '{1}' format: {self repository name} ];
		menuItemGroup: BrMenuItemGroupConfiguration navigation;
		action: [ :anElement | 
			anElement phlow
				spawnTool: (GtGitPhlowTool new
						repository: (GtGitRepository fromIcebergRepository: self repository)) ]
]
