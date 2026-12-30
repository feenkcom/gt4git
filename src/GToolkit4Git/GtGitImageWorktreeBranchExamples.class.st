Class {
	#name : #GtGitImageWorktreeBranchExamples,
	#superclass : #Object,
	#category : #'GToolkit4Git-Examples'
}

{ #category : #examples }
GtGitImageWorktreeBranchExamples >> branchDetails [
	<gtExample>
	| branch view |
	"This synthetic branch is a standalone snapshot without a live cache."
	branch := self groupedBranches last
			manager: nil;
			yourself.
	self assert: branch manager isNil.
	view := branch gtWorktreesFor: GtPhlowView empty.
	self assert: view itemsProviderComputation value equals: branch registrations.
	self
		assert: branch registrations first checkoutDirectory
		equals: branch registrations second checkoutDirectory.
	self
		assert: branch registrations first head ~= branch registrations second head.
	self assert: branch registrations second attributes size equals: 1.
	^ branch.
]

{ #category : #examples }
GtGitImageWorktreeBranchExamples >> branchSelection [
	<gtExample>
	| manager registrations branches view branch selected detachedView detached |
	registrations := self registrations.
	manager := GtGitImageWorktrees new
			cacheDirectory: FileSystem memory root;
			yourself.
	branches := manager branchesFrom: registrations.
	view := manager gtWorktreesFor: GtPhlowView empty.
	view items: [ branches. ].
	branch := view itemsProviderComputation value last.
	selected := view transformation transformedValueFrom: branch selection: #(2).
	self assert: selected == branch.
	self assert: selected class equals: GtGitImageWorktreeBranch.
	self assert: selected branch equals: 'refs/heads/gt-images/example'.
	self assert: selected registrations equals: (registrations first: 2).
	detachedView := manager gtDetachedWorktreesFor: GtPhlowView empty.
	detachedView items: [ registrations select: [ :each | each branch isNil. ]. ].
	detached := detachedView itemsProviderComputation value first.
	self assert: detached == registrations third.
	self assert: detached branch isNil.
	self assert: detached exists not.
	self
		assert: (detachedView transformation transformedValueFrom: detached selection: #(1))
				== detached.
	self
		assert: ((branches flatCollect: #registrations) , {detached}) size
		equals: registrations size.
	^ manager.
]

{ #category : #examples }
GtGitImageWorktreeBranchExamples >> emptyBranches [
	<gtExample>
	| manager |
	manager := GtGitImageWorktrees new.
	self assert: (manager branchesFrom: #()) isEmpty.
	self assert: (manager branchesFrom: {self registrations third}) isEmpty.
	^ manager.
]

{ #category : #examples }
GtGitImageWorktreeBranchExamples >> groupedBranches [
	<gtExample>
	| registrations branches |
	registrations := self registrations.
	branches := GtGitImageWorktrees new branchesFrom: registrations.
	self assert: branches size equals: 2.
	self
		assert: (branches collect: #branch)
		equals: #('refs/heads/example' 'refs/heads/gt-images/example').
	self assert: branches last registrations equals: (registrations first: 2).
	self assert: branches last registrations first == registrations first.
	self assert: branches last registrations second == registrations second.
	self assert: (branches flatCollect: #registrations) size equals: 3.
	^ branches.
]

{ #category : #examples }
GtGitImageWorktreeBranchExamples >> registrations [
	<gtExample>
	| root first second detached other |
	root := FileSystem memory root.
	first := GtGitImageRegisteredWorktree new
			repositoryPath: 'owner/one';
			centralDirectory: root / 'cache' / 'owner' / 'one';
			checkoutDirectory: root / 'image' / 'gitreps' / 'owner' / 'one';
			branch: 'refs/heads/gt-images/example';
			head: 'abc';
			attributes: Dictionary new;
			yourself.
	second := GtGitImageRegisteredWorktree new
			repositoryPath: 'owner/two';
			centralDirectory: root / 'cache' / 'owner' / 'two';
			checkoutDirectory: first checkoutDirectory;
			branch: first branch;
			head: 'def';
			attributes: (Dictionary new
					at: 'locked' put: 'retained collision';
					yourself);
			yourself.
	detached := GtGitImageRegisteredWorktree new
			repositoryPath: first repositoryPath;
			centralDirectory: first centralDirectory;
			checkoutDirectory: root / 'detached';
			head: 'abc';
			attributes: (Dictionary new
					at: 'detached' put: '';
					yourself);
			yourself.
	other := GtGitImageRegisteredWorktree new
			repositoryPath: first repositoryPath;
			centralDirectory: first centralDirectory;
			checkoutDirectory: root / 'other';
			branch: 'refs/heads/example';
			head: 'def';
			attributes: Dictionary new;
			yourself.
	^ {first.
		second.
		detached.
		other}.
]
