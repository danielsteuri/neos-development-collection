Feature: Create node aggregate with node with dimensions

  Background:
    Given using the following content dimensions:
      | Identifier | Values    | Generalizations |
      | language   | de,gsw,fr | gsw->de, fr     |
    And using the following node types:
    """yaml
    'Neos.ContentRepository:Root': {}
    'Neos.Neos:Sites':
      superTypes:
        'Neos.ContentRepository:Root': true
    'Neos.Neos:Site':
      superTypes:
        'Neos.Neos:Document': true
    'Neos.Neos:Document':
      properties:
        title:
          type: string
        uriPathSegment:
          type: string
    'Neos.Neos:Test.DocumentType':
      superTypes:
        'Neos.Neos:Document': true
      childNodes:
        main:
          type: 'Neos.Neos:ContentCollection'
    'Neos.Neos:Content': {}
    'Neos.Neos:ContentCollection': {}
    'Neos.Neos:Test.ContentType':
      superTypes:
        'Neos.Neos:Content': true
    """
    And using identifier "default", I define a content repository
    And I am in content repository "default"
    And the command CreateRootWorkspace is executed with payload:
      | Key                  | Value                |
      | workspaceName        | "live"               |
      | workspaceTitle       | "Live"               |
      | workspaceDescription | "The live workspace" |
      | newContentStreamId   | "cs-identifier"      |

    And I am in workspace "live"
    And I am in dimension space point {"language": "de"}
    And the command CreateRootNodeAggregateWithNode is executed with payload:
      | Key             | Value             |
      | nodeAggregateId | "root"            |
      | nodeTypeName    | "Neos.Neos:Sites" |

    And the command CreateNodeAggregateWithNode is executed with payload:
      | Key                   | Value            |
      | nodeAggregateId       | "site"           |
      | nodeTypeName          | "Neos.Neos:Site" |
      | parentNodeAggregateId | "root"           |
      | nodeName              | "site"           |

    And the command CreateNodeVariant is executed with payload:
      | Key             | Value             |
      | nodeAggregateId | "site"            |
      | sourceOrigin    | {"language":"de"} |
      | targetOrigin    | {"language":"fr"} |

    When the command CreateWorkspace is executed with payload:
      | Key                | Value            |
      | workspaceName      | "user-workspace" |
      | baseWorkspaceName  | "live"           |
      | newContentStreamId | "user-cs-id"     |

  Scenario: Nodes on live workspace have been created
    Given I am in workspace "live"

    And the following CreateNodeAggregateWithNode commands are executed:
      | nodeAggregateId        | parentNodeAggregateId  | nodeTypeName                | initialPropertyValues                              | tetheredDescendantNodeAggregateIds |
      | sir-david-nodenborough | site                   | Neos.Neos:Test.DocumentType | {}                                                 | { "main": "main-1"}                |
      | nody-mc-nodeface       | sir-david-nodenborough | Neos.Neos:Test.DocumentType | {"title": "This is a text about Nody Mc Nodeface"} | { "main": "main-2"}                |

    Then I am in dimension space point {"language": "fr"}
    When the command CreateNodeAggregateWithNode is executed with payload:
      | Key                                | Value                                                                 |
      | nodeAggregateId                    | "sir-nodeward-nodington-iii"                                          |
      | nodeTypeName                       | "Neos.Neos:Test.DocumentType"                                         |
      | parentNodeAggregateId              | "site"                                                                |
      | initialPropertyValues              | {"title": "This is a extended text about Sir Nodeward Nodington III"} |
      | tetheredDescendantNodeAggregateIds | { "main": "main-4"}                                                   |

    Given I am in workspace "live"
    Then I am in dimension space point {"language": "de"}
    Then I expect no publishable changes in "site"

    Then I am in dimension space point {"language": "fr"}
    Then I expect no publishable changes in "site"

    Then I am in dimension space point {"language": "gsw"}
    Then I expect no publishable changes in "site"

  Scenario: Single Node on user workspace has been created
    When the command CreateNodeAggregateWithNode is executed with payload:
      | Key                                | Value                         |
      | nodeAggregateId                    | "sir-david-nodenborough"      |
      | nodeTypeName                       | "Neos.Neos:Test.DocumentType" |
      | parentNodeAggregateId              | "site"                        |
      | tetheredDescendantNodeAggregateIds | { "main": "main"}             |

    Given I am in workspace "user-workspace"
    Then the command RebaseWorkspace is executed with payload:
      | Key           | Value            |
      | workspaceName | "user-workspace" |

    When the command CreateNodeAggregateWithNode is executed with payload:
      | Key                   | Value                        |
      | nodeAggregateId       | "davids-child"               |
      | nodeTypeName          | "Neos.Neos:Test.ContentType" |
      | parentNodeAggregateId | "main"                       |

    Given I am in workspace "user-workspace"
    Then I am in dimension space point {"language": "de"}
    Then I expect the following publishable changes in "davids-child":
      | nodeaggregateid |
      | davids-child    |

    Then I expect the following publishable changes in "site":
      | nodeaggregateid |
      | davids-child    |

    Then I expect no publishable changes in "nody-mc-nodeface"

    Then I am in dimension space point {"language": "fr"}
    Then I expect no publishable changes in "site"

    Then I am in dimension space point {"language": "gsw"}
    # todo
    Then I expect the following publishable changes in "site":
      | nodeaggregateid |
      | davids-child    |

    Given I am in workspace "live"
    Then I am in dimension space point {"language": "de"}
    Then I expect no publishable changes in "site"

    Then I am in dimension space point {"language": "fr"}
    Then I expect no publishable changes in "site"

    Then I am in dimension space point {"language": "gsw"}
    Then I expect no publishable changes in "site"
