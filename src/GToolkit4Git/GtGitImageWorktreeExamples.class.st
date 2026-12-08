Class {
	#name : #GtGitImageWorktreeExamples,
	#superclass : #Object,
	#category : #'GToolkit4Git-Examples'
}

{ #category : #initialization }
GtGitImageWorktreeExamples >> commit: aMessage in: aRepository [
	aRepository
		runGitWithArgs: {'-c'.
				'user.name=GT Example'.
				'-c'.
				'user.email=gt-example@example.invalid'.
				'-c'.
				'commit.gpgsign=false'.
				'-c'.
				'core.hooksPath=/dev/null'.
				'commit'.
				'--allow-empty'.
				'--no-verify'.
				'-m'.
				aMessage}
]

{ #category : #examples }
GtGitImageWorktreeExamples >> comparisonWithConflictingTracking [
	<gtExample>
	| repository cli view commits button |
	repository := self comparisonWithManifestIntegrationBranch.
	cli := repository repository.
	cli
		runGitWithArgs: #('update-ref' 'refs/remotes/origin/gt-images/example' 'HEAD').
	cli runGitWithArgs: #('config' 'branch.gt-images/example.remote' 'origin').
	cli
		runGitWithArgs: #('config' 'branch.gt-images/example.merge' 'refs/heads/gt-images/example').
	view := GtPhlowView new on: repository perform: #gtCommitsFor:.
	self
		assert: view label value
		equals: 'Commits compared with refs/remotes/origin/integration'.
	self assert: view originalView itemsProviderComputation value size equals: 2.
	self
		assert: (repository incomingCountForImageBranch: repository imageWorktreeBranch)
		equals: 1.
	self assert: repository outgoingCountForStatus equals: 1.
	commits := repository viewModel outgoingCommits.
	self assert: commits size equals: 1.
	self assert: commits first id equals: cli head commit id.
	button := (GtGitRepositoryElement on: cli) createPushButtonForCommits: commits.
	self assert: button label asString equals: 'Push 1'.
	cli runGitWithArgs: #('update-ref' 'refs/remotes/origin/release' 'HEAD').
	cli
		runGitWithArgs: #('config' 'branch.gt-images/example.merge' 'refs/heads/release').
	self
		assert: (repository
				availableIntegrationRefForImageBranch: repository imageWorktreeBranch
				ifUnavailable: [ :message | self error: message ])
		equals: 'refs/remotes/origin/integration'.
	^ repository
]

{ #category : #examples }
GtGitImageWorktreeExamples >> comparisonWithImageBranchAsIntegrationRef [
	<gtExample>
	| repository cli view |
	repository := self repositoryWithImageWorktree.
	cli := repository repository.
	cli runGitWithArgs: #('config' 'branch.gt-images/example.remote' 'origin').
	#('refs/heads/gt-images/other' 'refs/heads/HEAD')
		do: [ :ref | 
			cli
				runGitWithArgs: {'config'.
						'branch.gt-images/example.merge'.
						ref}.
			view := GtPhlowView new on: repository perform: #gtCommitsFor:.
			self
				assert: view textBuilder value
				equals: 'The image branch must track a single non-image branch on origin.' ].
	cli
		runGitWithArgs: #('config' 'branch.gt-images/example.merge' 'refs/heads/integration').
	#('refs/remotes/origin/gt-images/other' 'refs/remotes/origin/HEAD')
		do: [ :ref | 
			cli
				runGitWithArgs: {'config'.
						'branch.gt-images/example.gtIntegrationRef'.
						ref}.
			view := GtPhlowView new on: repository perform: #gtCommitsFor:.
			self
				assert: view textBuilder value
				equals: 'The configured integration ref must name a single non-image branch on origin.' ].
	^ repository
]

{ #category : #examples }
GtGitImageWorktreeExamples >> comparisonWithInvalidIntegrationRef [
	<gtExample>
	| repository cli view |
	repository := self repositoryWithImageWorktree.
	cli := repository repository.
	cli
		runGitWithArgs: #('config' 'branch.gt-images/example.gtIntegrationRef' 'refs/remotes/origin/bad..name').
	view := GtPhlowView new on: repository perform: #gtCommitsFor:.
	self assert: view class equals: GtPhlowTextView.
	self
		assert: view textBuilder value
		equals: 'The configured integration ref must name a single non-image branch on origin.'.
	cli
		runGitWithArgs: #('config' 'branch.gt-images/example.gtIntegrationRef' 'refs/remotes/origin/integration').
	cli
		runGitWithArgs: #('config' '--add' 'branch.gt-images/example.gtIntegrationRef' 'refs/remotes/origin/another').
	view := GtPhlowView new on: repository perform: #gtCommitsFor:.
	self assert: view class equals: GtPhlowTextView.
	self
		assert: view textBuilder value
		equals: 'The configured integration ref must name a single non-image branch on origin.'.
	^ repository
]

{ #category : #examples }
GtGitImageWorktreeExamples >> comparisonWithInvalidTracking [
	<gtExample>
	| repository cli view |
	repository := self repositoryWithImageWorktree.
	cli := repository repository.
	cli runGitWithArgs: #('config' 'branch.gt-images/example.remote' 'elsewhere').
	cli
		runGitWithArgs: #('config' 'branch.gt-images/example.merge' 'refs/heads/integration').
	view := GtPhlowView new on: repository perform: #gtCommitsFor:.
	self assert: view class equals: GtPhlowTextView.
	self
		assert: view textBuilder value
		equals: 'The image branch must track a single non-image branch on origin.'.
	cli runGitWithArgs: #('config' 'branch.gt-images/example.remote' 'origin').
	cli
		runGitWithArgs: #('config' '--add' 'branch.gt-images/example.merge' 'refs/heads/another').
	view := GtPhlowView new on: repository perform: #gtCommitsFor:.
	self assert: view class equals: GtPhlowTextView.
	self
		assert: view textBuilder value
		equals: 'The image branch must track a single non-image branch on origin.'.
	^ repository
]

{ #category : #examples }
GtGitImageWorktreeExamples >> comparisonWithManifestIntegrationBranch [
	<gtExample>
	| repository view list commits |
	repository := self repositoryWithImageWorktree.
	repository repository
		runGitWithArgs: #('config' 'branch.gt-images/example.gtIntegrationRef' 'refs/remotes/origin/integration').
	view := GtPhlowView new on: repository perform: #gtCommitsFor:.
	self assert: view class equals: GtPhlowLabelledView.
	self
		assert: view label value
		equals: 'Commits compared with refs/remotes/origin/integration'.
	list := view originalView.
	self
		assert: (list columns collect: #title) asArray
		equals: #('Status' 'Timestamp' 'Commit' 'Author' 'Description').
	self assert: list contextMenuActions isEmpty.
	commits := list itemsProviderComputation value.
	self assert: commits size equals: 2.
	self assert: commits first comment trimBoth equals: 'Commit on origin only'.
	self
		assert: (repository incomingCountForImageBranch: repository imageWorktreeBranch)
		equals: 1.
	self
		assert: commits last comment lines asArray
		equals: #('Image change' '' '@@@' 'Body after the separator').
	self
		assert: (list transformation transformedValueFrom: commits first selection: #(1)) id
		equals: commits first id.
	^ repository
]

{ #category : #examples }
GtGitImageWorktreeExamples >> comparisonWithMissingIntegrationRef [
	<gtExample>
	| repository view |
	repository := self repositoryWithImageWorktree.
	repository repository
		runGitWithArgs: #('config' 'branch.gt-images/example.gtIntegrationRef' 'refs/remotes/origin/missing').
	view := GtPhlowView new on: repository perform: #gtCommitsFor:.
	self assert: view class equals: GtPhlowTextView.
	self
		assert: view textBuilder value
		equals: 'The integration ref refs/remotes/origin/missing is missing locally.'.
	^ repository
]

{ #category : #examples }
GtGitImageWorktreeExamples >> comparisonWithoutIntegrationBranch [
	<gtExample>
	| repository view |
	repository := self repositoryWithImageWorktree.
	view := GtPhlowView new on: repository perform: #gtCommitsFor:.
	self assert: view class equals: GtPhlowTextView.
	self
		assert: (view textBuilder value includesSubstring: 'No origin integration branch').
	^ repository
]

{ #category : #examples }
GtGitImageWorktreeExamples >> emptyComparisonWithConfiguredOriginBranch [
	<gtExample>
	| repository cli view |
	repository := self repositoryWithImageWorktree.
	cli := repository repository.
	cli
		runGitWithArgs: #('update-ref' 'refs/remotes/origin/release/candidate' 'HEAD').
	cli runGitWithArgs: #('config' 'branch.gt-images/example.remote' 'origin').
	cli
		runGitWithArgs: #('config' 'branch.gt-images/example.merge' 'refs/heads/release/candidate').
	view := GtPhlowView new on: repository perform: #gtCommitsFor:.
	self assert: view class equals: GtPhlowTextView.
	self
		assert: view textBuilder value
		equals: 'Up to date with refs/remotes/origin/release/candidate.'.
	^ repository
]

{ #category : #examples }
GtGitImageWorktreeExamples >> emptyComparisonWithStagedChanges [
	<gtExample>
	| repository cli view |
	repository := self emptyComparisonWithConfiguredOriginBranch.
	cli := repository repository.
	cli location / 'staged.txt'
		writeStreamDo: [ :stream | stream nextPutAll: 'Staged change' ].
	view := GtPhlowView new on: repository perform: #gtCommitsFor:.
	self
		assert: view textBuilder value
		equals: 'Up to date with refs/remotes/origin/release/candidate.'.
	cli runGitWithArgs: #('add' '--' 'staged.txt').
	view := GtPhlowView new on: repository perform: #gtCommitsFor:.
	self
		assert: view textBuilder value lines asArray
		equals: #('Up to date with refs/remotes/origin/release/candidate.' 'There are staged changes.').
	^ repository
]

{ #category : #examples }
GtGitImageWorktreeExamples >> imageWorktreeWithLocalOrigin [
	<gtExample>
	| model image ordinary origin base |
	model := self repositoryWithImageWorktree.
	image := model repository.
	ordinary := IceGitCliRepository on: image location parent / 'ordinary'.
	origin := image location parent / 'origin.git'.
	ordinary
		runGitWithArgs: {'clone'.
				'--bare'.
				'--no-local'.
				'--single-branch'.
				'--branch'.
				'integration'.
				ordinary location fullName.
				origin fullName}.
	base := (image runGitWithArgs: #('rev-parse' 'HEAD^')) first.
	(IceGitCliRepository on: origin)
		runGitWithArgs: {'update-ref'.
				'refs/heads/gt-images/example'.
				base}.
	image
		runGitWithArgs: {'remote'.
				'add'.
				'origin'.
				origin fullName}.
	image
		runGitWithArgs: #('config' 'branch.gt-images/example.gtIntegrationRef' 'refs/remotes/origin/integration').
	image runGitWithArgs: #('config' 'user.name' 'GT Example').
	image runGitWithArgs: #('config' 'user.email' 'gt-example@example.invalid').
	image runGitWithArgs: #('config' 'commit.gpgsign' 'false').
	image runGitWithArgs: #('config' 'core.hooksPath' '/dev/null').
	self
		assert: (image runGitWithArgs: #('remote' 'get-url' 'origin')) first
		equals: origin fullName.
	^ model
]

{ #category : #examples }
GtGitImageWorktreeExamples >> linkedWorktreeOnOrdinaryBranch [
	<gtExample>
	| repository view |
	repository := self repositoryWithImageWorktree.
	repository repository
		runGitWithArgs: #('switch' '-c' 'ordinary/example' '--no-track' 'refs/remotes/origin/integration').
	self
		assert: repository repository linkedWorktreeBranchName
		equals: 'ordinary/example'.
	self assert: repository imageWorktreeBranch isNil.
	view := GtPhlowView new on: repository perform: #gtCommitsFor:.
	self assert: view class equals: GtPhlowColumnedListView.
	^ repository
]

{ #category : #examples }
GtGitImageWorktreeExamples >> linkedWorktreeWithDetachedHead [
	<gtExample>
	| repository view |
	repository := self repositoryWithImageWorktree.
	repository repository
		runGitWithArgs: #('switch' '--detach' 'refs/remotes/origin/integration').
	self assert: repository repository linkedWorktreeBranchName isNil.
	self assert: repository imageWorktreeBranch isNil.
	view := GtPhlowView new on: repository perform: #gtCommitsFor:.
	self assert: view class equals: GtPhlowColumnedListView.
	^ repository
]

{ #category : #examples }
GtGitImageWorktreeExamples >> ordinaryRepositoryWithImageBranch [
	<gtExample>
	| fixture cli repository view |
	fixture := self repositoryWithImageWorktree.
	cli := IceGitCliRepository on: fixture repository location parent / 'ordinary'.
	cli runGitWithArgs: #('switch' '-c' 'gt-images/ordinary').
	repository := GtGitRepository fromIcebergRepository: cli.
	self assert: repository imageWorktreeBranch isNil.
	view := GtPhlowView new on: repository perform: #gtCommitsFor:.
	self assert: view class equals: GtPhlowColumnedListView.
	self
		assert: (view columns collect: #title) asArray
		equals: #('Status' 'Timestamp' 'Commit' 'Author' 'Description' 'Actions').
	self assert: view contextMenuActions size equals: 2.
	^ repository
]

{ #category : #examples }
GtGitImageWorktreeExamples >> outgoingStatusCountForImageWorktree [
	<gtExample>
	| repository |
	repository := self comparisonWithManifestIntegrationBranch.
	self assert: repository outgoingCountForStatus equals: 1.
	repository repository
		runGitWithArgs: #('update-ref' 'refs/remotes/origin/integration' 'HEAD').
	self assert: repository outgoingCountForStatus equals: 0.
	^ repository
]

{ #category : #examples }
GtGitImageWorktreeExamples >> outgoingStatusCountWithoutAvailableRef [
	<gtExample>
	| repository |
	repository := self comparisonWithMissingIntegrationRef.
	self assert: repository outgoingCountForStatus equals: 0.
	^ repository
]

{ #category : #examples }
GtGitImageWorktreeExamples >> pullIntegrationIntoImageBranch [
	<gtExample>
	| model image ordinary origin imageTip integrationTip originRefs |
	
	"Windows git may not handle --format"
	OSPlatform current isWindows ifTrue: [ ^ self ].
	
	
	model := self imageWorktreeWithLocalOrigin.
	image := model repository.
	ordinary := IceGitCliRepository on: image location parent / 'ordinary'.
	origin := IceGitCliRepository on: image location parent / 'origin.git'.
	image
		runGitWithArgs: #('-c' 'commit.gpgsign=false' '-c' 'core.hooksPath=/dev/null' 'commit' '--amend' '--allow-empty' '--no-verify' '-m' 'Image change').
	image runGitWithArgs: #('config' 'branch.gt-images/example.remote' 'origin').
	image
		runGitWithArgs: #('config' 'branch.gt-images/example.merge' 'refs/heads/gt-images/example').
	self commit: 'Later integration change' in: ordinary.
	origin
		runGitWithArgs: {'fetch'.
				ordinary location fullName.
				'refs/heads/integration:refs/heads/integration'}.
	integrationTip := (origin
			runGitWithArgs: #('rev-parse' 'refs/heads/integration')) first.
	imageTip := (image runGitWithArgs: #('rev-parse' 'HEAD')) first.
	originRefs := origin runGitWithArgs: #('show-ref' '--heads').
	image workingCopy referenceCommit: image headCommit.
	model pull.
	self
		assert: (image runGitWithArgs: #('rev-parse' 'refs/remotes/origin/integration')) first
		equals: integrationTip.
	self
		assert: (image
				runGitWithArgs: {'rev-list'.
						'--count'.
						'HEAD..' , integrationTip}) first
		equals: '0'.
	self
		assert: (image
				runGitWithArgs: {'rev-list'.
						'--count'.
						'HEAD..' , imageTip}) first
		equals: '0'.
	self assert: image linkedWorktreeBranchName equals: 'gt-images/example'.
	self
		assert: (model incomingCountForImageBranch: model imageWorktreeBranch)
		equals: 0.
	self
		assert: (origin runGitWithArgs: #('show-ref' '--heads'))
		equals: originRefs.
	^ model
]

{ #category : #examples }
GtGitImageWorktreeExamples >> pullWithoutIntegrationBranchDoesNotPush [
	<gtExample>
	| model image origin imageTip originRefs error |
	model := self imageWorktreeWithLocalOrigin.
	image := model repository.
	origin := IceGitCliRepository on: image location parent / 'origin.git'.
	image
		runGitWithArgs: #('config' '--unset-all' 'branch.gt-images/example.gtIntegrationRef').
	imageTip := image runGitWithArgs: #('rev-parse' 'HEAD').
	originRefs := origin runGitWithArgs: #('show-ref' '--heads').
	error := [ model pull.
		nil ] on: Error do: [ :exception | exception ].
	self assert: error isNotNil.
	self
		assert: error messageText
		equals: 'No origin integration branch is configured for this image branch.'.
	self
		assert: (origin runGitWithArgs: #('show-ref' '--heads'))
		equals: originRefs.
	self
		assert: (image
				runGitWithArgs: #('for-each-ref' '--format=%(upstream)' 'refs/heads/gt-images/example'))
				first trimBoth
		equals: ''.
	self assert: (image runGitWithArgs: #('rev-parse' 'HEAD')) equals: imageTip.
	^ model
]

{ #category : #examples }
GtGitImageWorktreeExamples >> pushConflictingImageToIntegration [
	<gtExample>
	| model image ordinary origin imageTip originRefs worktrees error |
	model := self imageWorktreeWithLocalOrigin.
	image := model repository.
	ordinary := IceGitCliRepository on: image location parent / 'ordinary'.
	origin := IceGitCliRepository on: image location parent / 'origin.git'.
	{image.
		ordinary}
		do: [ :repo | 
			repo location / 'conflict'
				writeStreamDo: [ :stream | stream nextPutAll: repo location basename ].
			repo runGitWithArgs: #('add' '--' 'conflict').
			self commit: 'Add conflicting file' in: repo ].
	origin
		runGitWithArgs: {'fetch'.
				ordinary location fullName.
				'refs/heads/integration:refs/heads/integration'}.
	imageTip := image runGitWithArgs: #('rev-parse' 'HEAD').
	originRefs := origin runGitWithArgs: #('show-ref' '--heads').
	worktrees := image runGitWithArgs: #('worktree' 'list' '--porcelain').
	error := [ model push.
		nil ] on: GtGitCliCommandError do: [ :exception | exception ].
	self assert: error isNotNil.
	self assert: error args first equals: 'merge'.
	self
		assert: (origin runGitWithArgs: #('show-ref' '--heads'))
		equals: originRefs.
	self assert: (image runGitWithArgs: #('rev-parse' 'HEAD')) equals: imageTip.
	self
		assert: (image runGitWithArgs: #('worktree' 'list' '--porcelain'))
		equals: worktrees.
	self assert: (image runGitWithArgs: #('status' '--porcelain')) isEmpty.
	self assert: (image location / 'conflict') contents equals: 'image'.
	^ model
]

{ #category : #examples }
GtGitImageWorktreeExamples >> pushCountForImageWorktree [
	<gtExample>
	| repository commits button |
	repository := self comparisonWithManifestIntegrationBranch.
	commits := repository viewModel outgoingCommits.
	self assert: commits size equals: 1.
	self assert: commits first id equals: repository repository head commit id.
	button := (GtGitRepositoryElement on: repository repository)
			createPushButtonForCommits: commits.
	self assert: button label asString equals: 'Push 1'.
	^ repository
]

{ #category : #examples }
GtGitImageWorktreeExamples >> pushCountForOrdinaryRepository [
	<gtExample>
	| fixture cli repository |
	
	"Windows needs fixing"
	OSPlatform current isWindows ifTrue: [ ^ self ].

	fixture := self repositoryWithImageWorktree.
	cli := IceGitCliRepository on: fixture repository location parent / 'ordinary'.
	cli
		runGitWithArgs: {'remote'.
				'add'.
				'origin'.
				cli location fullName}.
	cli runGitWithArgs: #('config' 'branch.integration.remote' 'origin').
	cli
		runGitWithArgs: #('config' 'branch.integration.merge' 'refs/heads/integration').
	self commit: 'Ordinary change' in: cli.
	repository := GtGitRepository fromIcebergRepository: cli.
	self assert: repository imageWorktreeBranch isNil.
	self assert: repository viewModel outgoingCommits size equals: 1.
	^ repository
]

{ #category : #examples }
GtGitImageWorktreeExamples >> pushCountWithoutIntegrationRef [
	<gtExample>
	| repository |
	repository := self comparisonWithMissingIntegrationRef.
	self assert: repository viewModel outgoingCommits isEmpty.
	^ repository
]

{ #category : #examples }
GtGitImageWorktreeExamples >> pushDivergentImageToIntegration [
	<gtExample>
	| model image origin imageTip originTip imageRemote worktrees status merged |
	model := self imageWorktreeWithLocalOrigin.
	image := model repository.
	origin := IceGitCliRepository on: image location parent / 'origin.git'.
	imageTip := (image runGitWithArgs: #('rev-parse' 'HEAD')) first.
	originTip := (origin runGitWithArgs: #('rev-parse' 'refs/heads/integration'))
			first.
	imageRemote := origin
			runGitWithArgs: #('rev-parse' 'refs/heads/gt-images/example').
	worktrees := image runGitWithArgs: #('worktree' 'list' '--porcelain').
	image location / 'dirty'
		writeStreamDo: [ :stream | stream nextPutAll: 'staged' ].
	image runGitWithArgs: #('add' '--' 'dirty').
	image location / 'dirty'
		writeStreamDo: [ :stream | stream nextPutAll: 'staged changes' ].
	status := image runGitWithArgs: #('status' '--porcelain').
	self assert: status asArray equals: #('AM dirty').
	model push.
	merged := origin
			runGitWithArgs: #('rev-list' '--parents' '-n' '1' 'refs/heads/integration').
	self
		assert: merged first substrings allButFirst
		equals: {originTip.
				imageTip}.
	self
		assert: (origin runGitWithArgs: #('rev-parse' 'refs/heads/gt-images/example'))
		equals: imageRemote.
	self
		assert: (image runGitWithArgs: #('rev-parse' 'HEAD')) first
		equals: imageTip.
	self
		assert: (image runGitWithArgs: #('worktree' 'list' '--porcelain'))
		equals: worktrees.
	self assert: (image runGitWithArgs: #('status' '--porcelain')) equals: status.
	self assert: (image location / 'dirty') contents equals: 'staged changes'.
	self assert: (image runGitWithArgs: #('show' ':dirty')) first equals: 'staged'.
	^ model
]

{ #category : #initialization }
GtGitImageWorktreeExamples >> repositoryWithImageWorktree [
	<gtExample>
	| directory ordinary imageLocation image |
	directory := (FileLocator temp / self class name / UUID new asString)
			ensureCreateDirectory.
	ordinary := IceGitCliRepository
			on: (directory / 'ordinary') ensureCreateDirectory.
	ordinary runGitWithArgs: #('init' '--initial-branch=integration').
	self commit: 'Shared history' in: ordinary.
	imageLocation := directory / 'image'.
	ordinary
		runGitWithArgs: {'worktree'.
				'add'.
				'-b'.
				'gt-images/example'.
				imageLocation fullName}.
	self commit: 'Commit on origin only' in: ordinary.
	ordinary
		runGitWithArgs: #('update-ref' 'refs/remotes/origin/integration' 'HEAD').
	image := IceGitCliRepository on: imageLocation.
	self
		commit: (String lf join: #('Image change' '' '@@@' 'Body after the separator'))
		in: image.
	self assert: ordinary linkedWorktreeBranchName isNil.
	self assert: image linkedWorktreeBranchName equals: 'gt-images/example'.
	^ GtGitRepository fromIcebergRepository: image
]
