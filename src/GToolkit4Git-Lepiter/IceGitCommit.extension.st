Extension { #name : #IceGitCommit }

{ #category : #'*GToolkit4Git-Lepiter' }
IceGitCommit >> gtGitCommitAnnotationBrowseFor: anAction [
	<gtAction>
	^ anAction button
		target: GtGitCommitAnnotationTarget;
		priority: 10;
		label: 'Browse';
		icon: BrGlamorousVectorIcons browse;
		menuItemPreview: [ '{1}' format: {self shortId} ];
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
