Extension { #name : #GtGitRepository }

{ #category : #'*GToolkit4Git-Lepiter' }
GtGitRepository >> gtGitRepositoryAnnotationBrowseFor: anAction [
	<gtAction>
	^ anAction button
		target: GtGitRepositoryAnnotationTarget;
		priority: 10;
		label: 'Browse';
		icon: BrGlamorousVectorIcons browse;
		menuItemPreview: [ '{1}' format: {self name} ];
		menuItemGroup: BrMenuItemGroupConfiguration navigation;
		action: [ :anElement | anElement phlow spawnTool: (GtGitPhlowTool new repository: self) ]
]

{ #category : #'*GToolkit4Git-Lepiter' }
GtGitRepository >> gtGitRepositoryAnnotationCopyLinkFor: anAction [
	<gtAction>
	^ anAction button
		target: GtGitRepositoryAnnotationTarget;
		priority: 30;
		label: 'Copy lepiter link';
		icon: BrGlamorousVectorIcons clipboard;
		menuItemPreview: [ '\{\{gtGitRepository:{1}\}\}' format: {self name} ];
		menuItemGroup: BrMenuItemGroupConfiguration editing;
		action: [ Clipboard clipboardText: ('\{\{gtGitRepository:{1}\}\}' format: {self name}) ]
]

{ #category : #'*GToolkit4Git-Lepiter' }
GtGitRepository >> gtGitRepositoryAnnotationCopyNameFor: anAction [
	<gtAction>
	^ anAction button
		target: GtGitRepositoryAnnotationTarget;
		priority: 20;
		label: 'Copy name';
		icon: BrGlamorousVectorIcons clipboard;
		menuItemPreview: [ '{1}' format: {self name} ];
		menuItemGroup: BrMenuItemGroupConfiguration editing;
		action: [ Clipboard clipboardText: self name ]
]
