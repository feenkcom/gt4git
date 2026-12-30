Class {
	#name : #GtGitImageRegisteredWorktree,
	#superclass : #Object,
	#traits : 'TGtGitImageWorktreeContext',
	#classTraits : 'TGtGitImageWorktreeContext classTrait',
	#instVars : [
		'repositoryPath',
		'centralDirectory',
		'checkoutDirectory',
		'head',
		'branch',
		'attributes'
	],
	#category : #'GToolkit4Git-Model'
}

{ #category : #accessing }
GtGitImageRegisteredWorktree >> actualCommonDirectory [
	| executor raw text |
	(self exists and: [ (checkoutDirectory / '.git') isFile. ]) ifFalse: [ ^ nil. ].
	executor := IceGitCliPlatform current executor.
	executor repository: (IceGitCliRepository on: checkoutDirectory).
	raw := [ executor
			runGitRawWithArgs: #('rev-parse' '--path-format=absolute' '--git-common-dir')
			for: #actualCommonDirectory. ]
			on: GtGitCliCommandError
			do: [ :error | ^ nil. ].
	text := raw utf8Decoded.
	(text isNotEmpty and: [ text last = Character lf. ]) ifFalse: [ ^ nil. ].
	^ GtGitImageWorktrees new normalizedDirectory: text allButLast.
]

{ #category : #accessing }
GtGitImageRegisteredWorktree >> attributes [
	^ attributes.
]

{ #category : #accessing }
GtGitImageRegisteredWorktree >> attributes: anObject [
	attributes := anObject.
]

{ #category : #accessing }
GtGitImageRegisteredWorktree >> branch [
	^ branch.
]

{ #category : #accessing }
GtGitImageRegisteredWorktree >> branch: anObject [
	branch := anObject.
]

{ #category : #accessing }
GtGitImageRegisteredWorktree >> branchDescription [
	^ branch ifNil: [ 'detached'. ].
]

{ #category : #accessing }
GtGitImageRegisteredWorktree >> centralDirectory [
	^ centralDirectory.
]

{ #category : #accessing }
GtGitImageRegisteredWorktree >> centralDirectory: anObject [
	centralDirectory := anObject.
]

{ #category : #accessing }
GtGitImageRegisteredWorktree >> checkoutDirectory [
	^ checkoutDirectory.
]

{ #category : #accessing }
GtGitImageRegisteredWorktree >> checkoutDirectory: anObject [
	checkoutDirectory := anObject.
]

{ #category : #'integration operations' }
GtGitImageRegisteredWorktree >> contextualOperationSymbols [
	^ #(pullOrigin pushOrigin recreate removeImage).
]

{ #category : #testing }
GtGitImageRegisteredWorktree >> exists [
	^ checkoutDirectory isDirectory.
]

{ #category : #'pull operations' }
GtGitImageRegisteredWorktree >> gtActionPullOriginFor: anAction [
	<gtAction>
	| reason |
	reason := self operationUnavailableReasonFor: #pullOrigin.
	^ anAction button
		label: (reason ifNil: [ 'Pull from origin'. ] ifNotNil: [ 'Pull unavailable'. ]);
		priority: 2;
		tooltip: (reason
				ifNil: [ 'Resolve the origin integration branch and pull this exact checkout'. ]);
		action: [ :button | 
			reason
				ifNil: [ self openOperation: #pullOrigin from: button. ]
				ifNotNil: [ button phlow spawnObject: reason. ]. ].
]

{ #category : #views }
GtGitImageRegisteredWorktree >> gtActionPushOriginFor: anAction [
	<gtAction>
	| reason |
	reason := self operationUnavailableReasonFor: #pushOrigin.
	^ anAction button
		label: (reason ifNil: [ 'Push to origin'. ] ifNotNil: [ 'Push unavailable'. ]);
		priority: 3;
		tooltip: (reason
				ifNil: [ 'Review exact checkout, committed scope and destination before Push'. ]);
		action: [ :button | 
			reason
				ifNil: [ self openOperation: #pushOrigin from: button. ]
				ifNotNil: [ button phlow spawnObject: reason. ]. ].
]

{ #category : #'gt-actions' }
GtGitImageRegisteredWorktree >> gtActionRecreateFor: anAction [
	<gtAction>
	| reason |
	reason := self operationUnavailableReasonFor: #recreate.
	^ anAction button
		label: (reason ifNil: [ 'Recreate checkout'. ] ifNotNil: [ 'Recreate unavailable'. ]);
		priority: 4;
		tooltip: (reason
				ifNil: [ 'Review the exact checkout and force option before recreating'. ]);
		action: [ :button | 
			reason
				ifNil: [ self openOperation: #recreate from: button. ]
				ifNotNil: [ button phlow spawnObject: reason. ]. ].
]

{ #category : #'gt-actions' }
GtGitImageRegisteredWorktree >> gtActionRemoveFor: anAction [
	<gtAction>
	| reason |
	reason := self operationUnavailableReasonFor: #removeImage.
	^ anAction button
		label: (reason ifNil: [ 'Remove checkout'. ] ifNotNil: [ 'Remove unavailable'. ]);
		priority: 5;
		tooltip: (reason
				ifNil: [ 'Review exact checkout, Force and branch deletion before removal'. ]);
		action: [ :button | 
			reason
				ifNil: [ self openOperation: #removeImage from: button. ]
				ifNotNil: [ button phlow spawnObject: reason. ]. ].
]

{ #category : #views }
GtGitImageRegisteredWorktree >> gtRegistrationFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Registration';
		priority: 5;
		question: 'Which checkout and Git registration does this worktree describe?';
		items: [ {{'Repository'.
					repositoryPath}.
				{'Central repository'.
					centralDirectory}.
				{'Checkout'.
					checkoutDirectory}.
				{'Exists'.
					self exists}.
				{'Registered'.
					self isRegistered}.
				{'Branch'.
					self branchDescription}.
				{'HEAD'.
					head}.
				{'Owned checkout'.
					self isOwnedCheckout}.
				{'Actual common directory'.
					self actualCommonDirectory}.
				{'Attributes'.
					attributes}}. ];
		column: 'Property' text: #first;
		column: 'Value' text: #second;
		send: #last.
]

{ #category : #accessing }
GtGitImageRegisteredWorktree >> head [
	^ head.
]

{ #category : #accessing }
GtGitImageRegisteredWorktree >> head: anObject [
	head := anObject.
]

{ #category : #testing }
GtGitImageRegisteredWorktree >> isOwnedCheckout [
	| actual |
	actual := self actualCommonDirectory.
	^ actual notNil
		and: [ actual = (GtGitImageWorktrees new normalizedDirectory: centralDirectory). ].
]

{ #category : #testing }
GtGitImageRegisteredWorktree >> isRegistered [
	^ true.
]

{ #category : #'contextual operations' }
GtGitImageRegisteredWorktree >> operationUnavailableReasonFor: aSymbol [
	manager ifNil: [ ^ 'This snapshot has no owning worktree manager.'. ].
	self workspaceDirectory
		ifNil: [ ^ 'Checkout is outside the recognized image layout.'. ].
	((#(recreate removeImage) includes: aSymbol)
		and: [ (manager normalizedDirectory: checkoutDirectory)
				~= (manager normalizedDirectory: self workspaceDirectory / repositoryPath). ])
		ifTrue: [ ^ 'This operation is unavailable for a relocated checkout; select the canonical repository checkout.'. ].
	((#(pullOrigin pushOrigin recreate removeImage) includes: aSymbol)
		and: [ self exists and: [ self isOwnedCheckout not. ]. ])
		ifTrue: [ ^ 'Checkout belongs to a different repository.'. ].
	(#(pullOrigin pushOrigin removeImage) includes: aSymbol)
		ifTrue: [ self exists ifFalse: [ ^ 'Checkout directory is missing.'. ].
			self isOwnedCheckout
				ifFalse: [ ^ 'Checkout belongs to a different repository.'. ]. ].
	(#(pullOrigin pushOrigin) includes: aSymbol)
		ifTrue: [ branch ifNil: [ ^ 'Detached checkout has no image branch to integrate.'. ].
			branch = ('refs/heads/gt-images/' , self workspaceDirectory parent basename)
				ifFalse: [ ^ 'Checkout is not on its image branch.'. ]. ].
	^ nil.
]

{ #category : #'contextual operations' }
GtGitImageRegisteredWorktree >> prefillOperationRequest: aRequest [
	aRequest
		repositoryPath: repositoryPath;
		repositorySelection: repositoryPath.
	self workspaceDirectory
		ifNotNil: [ :root | aRequest imagePath: root parent fullName. ].
	branch
		ifNotNil: [ aRequest
				branch: ((branch beginsWith: 'refs/heads/')
						ifTrue: [ branch allButFirst: 11. ]
						ifFalse: [ branch. ]). ].
]

{ #category : #'pull operations' }
GtGitImageRegisteredWorktree >> pullRegistrations [
	^ {self}.
]

{ #category : #navigation }
GtGitImageRegisteredWorktree >> repository [
	self isOwnedCheckout ifFalse: [ ^ self. ].
	^ GtGitRepository
		fromIcebergRepository: (IceGitCliRepository on: checkoutDirectory).
]

{ #category : #accessing }
GtGitImageRegisteredWorktree >> repositoryPath [
	^ repositoryPath.
]

{ #category : #accessing }
GtGitImageRegisteredWorktree >> repositoryPath: anObject [
	repositoryPath := anObject.
]

{ #category : #accessing }
GtGitImageRegisteredWorktree >> workspaceDirectory [
	| root |
	root := checkoutDirectory parent parent.
	^ root basename = 'gitreps' ifTrue: [ root. ] ifFalse: [ nil. ].
]
