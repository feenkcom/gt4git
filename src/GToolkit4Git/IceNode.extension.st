Extension { #name : #IceNode }

{ #category : #'*GToolkit4Git' }
IceNode >> copyNameToClipboard [

	self definition copyNameToClipboard
]

{ #category : #'*GToolkit4Git' }
IceNode >> gtBrowseActionFor: anAction [
	<gtAction>
	self value definition needsRepositoryForTool ifTrue: [ ^ anAction noAction ].

	^ anAction button
		priority: 1;
		label: 'Browse';
		icon: BrGlamorousVectorIcons emphasizedBrowse;
		tooltip: 'Browse current version';
		action: [ :aButton | 
			aButton phlow spawnTool: (self value definition toolIn: nil) ]
]

{ #category : #'*GToolkit4Git' }
IceNode >> gtResolveConflictActionForView: aView [

	aView
		actionDropdownButtonLabel: 'Resolve'
		tooltip: 'Resolve Conflict'
		content: [ :aDropdown :aTarget | 
			| leftButton rightButton |
			leftButton := BrButton new.
			leftButton
				aptitude: BrGlamorousButtonWithLabelAptitude;
				label: 'Choose Repository';
				disabled: self value isRightChosen;
				margin: (BlInsets right: 5);
				action: [ 
					self value selectRight.
					Iceberg announcer announce: GtIceMergeConflictResolved new.
					aDropdown enqueueTask: (BlTaskAction new action: [ 
									 aDropdown dispatchEvent:
											 (BrDropdownHideWish new anchor: aDropdown) ]).
					rightButton phlow fireToolUpdateWish ].

			rightButton := BrButton new.
			rightButton
				aptitude: BrGlamorousButtonWithLabelAptitude;
				label: 'Choose Local';
				disabled: self value isLeftChosen;
				action: [ 
					self value selectLeft.
					Iceberg announcer announce: GtIceMergeConflictResolved new.
					aDropdown enqueueTask: (BlTaskAction new action: [ 
									 aDropdown dispatchEvent:
											 (BrDropdownHideWish new anchor: aDropdown) ]).
					rightButton phlow fireToolUpdateWish ].

			BrHorizontalPane new
				hFitContent;
				vFitContentLimited;
				padding: (BlInsets all: 10);
				addChildren: { 
						leftButton.
						rightButton } ] 
]

{ #category : #'*GToolkit4Git' }
IceNode >> gtTwoPanesDiffElement [
	| definition before after change stencil snippetStyler |
	definition := self definition.
	before := self value rightContents.
	after := self value leftContents.
	((definition isKindOf: IceCodeDefinition)
		and: [ definition isMethodDefinition ])
		ifTrue: [ ^ (GtMethodDiffElement
				forClass: (definition contextClass ifNil: [ UndefinedObject ])
				from: before
				to: after
				using: GtSmaCCDiffSplitter forPharo)
				asScrollableDiffFromLabel: 'Repository:'
				toLabel: 'Working Copy (local):' ].
	change := definition class gtDiffChangeFrom: before to: after.
	stencil := GtDiffElementWithLabelStencil new
			fromLabelText: 'Repository:';
			toLabelText: 'Working Copy (local):';
			change: change.
	(definition isKindOf: IceCodeDefinition)
		ifTrue: [ snippetStyler := [ :source | 
				GtPharoStyler new
					coderViewModel: (GtPharoSnippetCoder forSource: source) asCoderViewModel;
					yourself ].
			stencil
				leftStyler: (snippetStyler value: change from);
				rightStyler: (snippetStyler value: change to) ]
		ifFalse: [ stencil styler: definition class gtStyler ].
	^ stencil create
]

{ #category : #'*GToolkit4Git' }
IceNode >> gtViewChildrenTreeFor: aView [
	<gtView>
	
	^ aView columnedTree
		title: 'Children';
		priority: 30;
		items: [ { self } ];
		children: [ :each | each children ];
		column: 'Node' text: [ :aNode | aNode gtDisplayString ];
		column: 'Value' text: [ :aNode | aNode value gtDisplayString ];
		expandAll
]

{ #category : #'*GToolkit4Git' }
IceNode >> gtViewDiffFor: aView [
	<gtView>
	
	((self value isKindOf: IceOperation) or: [ 
		 self value isKindOf: IceOperationMerge ]) ifFalse: [ ^ aView empty ].

	^ aView textEditor
		title: 'Diff (in place)' translated;
		priority: 40;
		text: [ :anEditor | 
			GtEpiceaDiffStencil new
				from: self value rightContents;
				to: self value leftContents;
				create ];
		in: [ :currentView | 
			self value isConflict ifTrue: [ 
				self gtResolveConflictActionForView: currentView ] ];
		yourself
]

{ #category : #'*GToolkit4Git' }
IceNode >> gtViewTwoPanesDiffFor: aView [
	<gtView>
	^ aView explicit
		title: 'Diff';
		priority: 19;
		stencil: [ self gtTwoPanesDiffElement ];
		in: [ :currentView | 
			self value isConflict
				ifTrue: [ self gtResolveConflictActionForView: currentView ] ];
		actionButtonIcon: BrGlamorousVectorIcons clipboard
			tooltip: 'Copy name to clipboard'
			action: [ self copyNameToClipboard ];
		yourself
]
