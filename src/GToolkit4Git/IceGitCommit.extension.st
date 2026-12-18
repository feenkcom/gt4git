Extension { #name : #IceGitCommit }

{ #category : #'*GToolkit4Git' }
IceGitCommit >> cliGitCommit [
	^repository commitFromGitCommit: self id
]

{ #category : #'*GToolkit4Git' }
IceGitCommit >> gtActionCheckoutFor: anAction [
	<gtAction>
	^ anAction dropdown
		label: 'Checkout';
		content: [ :aDropdown | 
			BrSimpleList new
				margin: (BlInsets all: 5);
				items: IceCheckoutStrategy allGtStrategies;
				itemStencil: [ BrLabel new hMatchParent
						aptitude: BrGlamorousLabelAptitude + BrGlamorousListItemAptitude ];
				itemDataBinder: [ :aLabel :aStrategy | 
					aLabel
						text: aStrategy gtDescription;
						when: BlClickEvent
							do: [ :_ | 
								aStrategy
									committish: self;
									lepiterWorkingCopy: self repository lepiterWorkingCopy;
									checkoutOn: self repository workingCopy.
								aDropdown fireEvent: BrDropdownHideWish new ] ] ]
]

{ #category : #'*GToolkit4Git' }
IceGitCommit >> gtChangesFor: aView [
	<gtView>
	
	^ aView forward
		title: 'Changes';
		priority: 15;
		object: [ IceDiff from: self to: (self ancestorIds ifEmpty: [ self ] ifNotEmpty: [ self parent ]) ];
		view: #gtViewInspectorDiffFor:
]

{ #category : #'*GToolkit4Git' }
IceGitCommit >> gtCommentFor: aView [
	<gtView>
	
	^ aView text
		title: 'Comment';
		priority: 20;
		text: [ self comment ]
]

{ #category : #'*GToolkit4Git' }
IceGitCommit >> gtFileSystemItemsFor: aView [
	<gtView>
	^ aView forward
		title: 'File system' translated;
		priority: 55;
		object: [ self fileSystem ];
		view: #gtTreeFor:
]

{ #category : #'*GToolkit4Git' }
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

{ #category : #'*GToolkit4Git' }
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

{ #category : #'*GToolkit4Git' }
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

{ #category : #'*GToolkit4Git' }
IceGitCommit >> gtGitCommitAnnotationLink [
	^ '\{\{gtGitCommit:{1}|commit={2}\}\}'
		format: {self repository name.
				self shortId}
]

{ #category : #'*GToolkit4Git' }
IceGitCommit >> gtViewLepitereDatabasesFor: aView [
	<gtView>
	^ aView forward 
		title: 'Lepiter databases';
		priority: 50;
		object: [ self lepiterDatabases ];
		view: #gtItemsFor:
]

{ #category : #'*GToolkit4Git' }
IceGitCommit >> gtViewPackagesFor: aView [
	<gtView>
	^ aView columnedList 
		title: 'Packages';
		priority: 45;
		items: [ self packages ];
		column: 'Package Name' text: [ :aPackage | aPackage name ];
		column: 'Status' text: [ :aPackage |
			aPackage isLoaded 
				ifTrue: 'loaded' 
				ifFalse: 'not loaded' ]
]

{ #category : #'*GToolkit4Git' }
IceGitCommit >> includesKnowledgeWithId: anUuid [
	^ self lepiterDatabases anySatisfy: [ :anInCommitDatabase |
		anInCommitDatabase database uuid = anUuid ]
]

{ #category : #'*GToolkit4Git' }
IceGitCommit >> lepiterDatabases [
	| databaseFolders |
	databaseFolders := self fileSystem children 
		select: [ :aFileOrFolder | aFileOrFolder isLepiterDatabaseFolder ].
	^ databaseFolders collect: [ :aFolder |
	 	GtLepiterInsideCommitDatabase new
	 		commit: self;
	 		localRoot: aFolder ]
]

{ #category : #'*GToolkit4Git' }
IceGitCommit >> resolveDelta: aGtDiffDelta [
	^ (self fileSystem resolve: aGtDiffDelta oldFileRelative) asFileReference
]

{ #category : #'*GToolkit4Git' }
IceGitCommit >> revert [
	^ self libgitCommit revert = 0
]

{ #category : #'*GToolkit4Git' }
IceGitCommit >> snapshotForKnowledgeWithId: anUuid [
	| inCommitDatabase |
	inCommitDatabase := self lepiterDatabases detect: [ :anInCommitDatabase |
		anInCommitDatabase database uuid = anUuid ].
	^ GtLepiterDatabaseSnapshot 
		fromDatabase: inCommitDatabase database
		inRepository: self repository
]
