Extension { #name : #CompiledMethod }

{ #category : #'*GToolkit4Git' }
CompiledMethod >> gtGitCommitsFor: aView [
	<gtView>
	| packageName |
	^ aView columnedList
		title: 'Git history';
		priority: 15;
		items: [ packageName := self package name.
			IceRepository registry
				detect: [ :each | each includesPackageNamed: packageName ]
				ifFound: [ :repo | repo log historyOfMethod: self ]
				ifNone: [ {} ] ];
		column: 'Timestamp'
			text: [ :each | each datetime ]
			width: 170;
		column: 'Author'
			text: [ :each | each author ]
			width: 100;
		column: 'Commit'
			text: [ :each | each commit shortId ]
			width: 100;
		column: 'Comment' text: [ :each | each comment ];
		actionButtonIcon: BrGlamorousVectorIcons branching
			tooltip: 'Browse the method''s Git repository'
			action: [ :button | 
				IceRepository registry
					detect: [ :each | each includesPackageNamed: packageName ]
					ifFound: [ :repository | 
						button phlow
							spawnTool: (GtGitPhlowTool new
									repository: (GtGitRepository fromIcebergRepository: repository)) ]
					ifNone: [ {} ] ];
		actionButtonIcon: BrGlamorousVectorIcons changes 
			tooltip: 'Pure git method versions' 
			action: [ :button |
				button phlow spawnObject: (PureGitMethodVersions with: self) ]
]

{ #category : #'*GToolkit4Git' }
CompiledMethod >> hasFeenkRepositoryAvailable [
	^ self isInAvailableGitRepositoryOwnedBy: 'feenkcom'
]

{ #category : #'*GToolkit4Git' }
CompiledMethod >> isInAvailableGitRepositoryOwnedBy: anOwnerName [
	^ self
		isInAvailableGitRepositoryOwnedBy: anOwnerName
		repositories: IceRepository registry
		historyRecords: (GtGitRepositoryRegistryHistory hasInstance
				ifTrue: [ GtGitRepositoryRegistryHistory instance records ]
				ifFalse: [ #() ])
]

{ #category : #'*GToolkit4Git' }
CompiledMethod >> isInAvailableGitRepositoryOwnedBy: anOwnerName repositories: repositories historyRecords: historyRecords [
	| package matchingRepositories |
	package := self isExtension
			ifTrue: [ self package ]
			ifFalse: [ self methodClass package ].
	package ifNil: [ ^ false ].
	matchingRepositories := repositories
			select: [ :repository | repository includesPackageNamed: package name ].
	matchingRepositories
		ifNotEmpty: [ ^ matchingRepositories
				anySatisfy: [ :repository | 
					repository remotes
						anySatisfy: [ :remote | 
							(remote detailedInfo asDictionary at: 'Repo Owner' ifAbsent: [ nil ])
								= anOwnerName ] ] ].
	^ historyRecords
		anySatisfy: [ :record | 
			(record includesPackageNamed: package name)
				and: [ record originUrl notNil
						and: [ | remote |
							remote := [ IceGitRemote url: record originUrl ]
									on: Error
									do: [ :error | nil ].
							remote notNil
								and: [ (remote detailedInfo asDictionary at: 'Repo Owner' ifAbsent: [ nil ])
										= anOwnerName ] ] ] ]
]
