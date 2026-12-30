Trait {
	#name : #TGtGitImageWorktreeContext,
	#instVars : [
		'manager'
	],
	#category : #'GToolkit4Git-Model'
}

{ #category : #'contextual operations' }
TGtGitImageWorktreeContext >> contextualMenuActions [
	^ self contextualMenuActionsFor: self contextualOperationSymbols.
]

{ #category : #'contextual operations' }
TGtGitImageWorktreeContext >> contextualMenuActionsFor: symbols [
	^ (symbols
		select: [ :symbol | (self operationUnavailableReasonFor: symbol) isNil. ])
		collect: [ :symbol | 
			GtPhlowContextMenuAction
				label: (GtGitImageWorktreeOperation specifications
						detect: [ :spec | spec first = symbol. ]) second
				action: [ :element | self openOperation: symbol from: element. ]. ].
]

{ #category : #'contextual operations' }
TGtGitImageWorktreeContext >> contextualOperationSymbols [
	^ #().
]

{ #category : #accessing }
TGtGitImageWorktreeContext >> manager [
	^ manager.
]

{ #category : #accessing }
TGtGitImageWorktreeContext >> manager: aManager [
	manager := aManager.
]

{ #category : #'pull operations' }
TGtGitImageWorktreeContext >> openOperation: aSymbol from: anElement [
	| reason request |
	reason := self operationUnavailableReasonFor: aSymbol.
	reason ifNotNil: [ self error: reason. ].
	request := self operationRequestFor: aSymbol.
	^ (aSymbol = #pullOrigin
		and: [ ((self isKindOf: GtGitImageRegisteredWorktree)
				or: [ self isKindOf: GtGitImageWorktreeBranch. ]) and: [ request isReady. ]. ])
		ifTrue: [ request startFrom: anElement. ]
		ifFalse: [ anElement phlow spawnObject: request. ].
]

{ #category : #'integration operations' }
TGtGitImageWorktreeContext >> operationRequestFor: aSymbol [
	| request requestClass |
	manager ifNil: [ self error: 'This snapshot has no owning worktree manager.'. ].
	requestClass := aSymbol
			caseOf: {[ #pullOrigin. ] -> [ GtGitImageWorktreePullOperation. ].
					[ #pushOrigin. ] -> [ GtGitImageWorktreePushOperation. ].
					[ #removeBranch. ] -> [ GtGitImageWorktreeRemoveBranchOperation. ].
					[ #removeImage. ] -> [ GtGitImageWorktreeRemoveOperation. ].
					[ #recreate. ] -> [ GtGitImageWorktreeRecreateOperation. ].
					[ #attach. ] -> [ GtGitImageWorktreeAttachOperation. ].
					[ #releaseBootstrap. ] -> [ GtGitImageWorktreeReleaseOperation. ]}
			otherwise: [ nil. ].
	request := requestClass
			ifNil: [ manager operationRequestFor: aSymbol. ]
			ifNotNil: [ requestClass new
					manager: manager;
					operation: aSymbol;
					yourself. ].
	request sourceContext: self.
	self prefillOperationRequest: request.
	^ request.
]

{ #category : #'contextual operations' }
TGtGitImageWorktreeContext >> operationUnavailableReasonFor: aSymbol [
	manager ifNil: [ ^ 'This snapshot has no owning worktree manager.'. ].
	^ nil.
]

{ #category : #'contextual operations' }
TGtGitImageWorktreeContext >> withManagerUpdates: aView [
	manager
		ifNotNil: [ aView updateWhen: GtGitImageWorktreesChanged in: [ manager announcer. ]. ].
	^ aView.
]
