<?php

/*
 * This file is part of the Neos.ContentRepository.TestSuite package.
 *
 * (c) Contributors of the Neos Project - www.neos.io
 *
 * This package is Open Source Software. For the full copyright and license
 * information, please view the LICENSE file which was distributed with this
 * source code.
 */

declare(strict_types=1);

namespace Neos\ContentRepository\TestSuite\Behavior\Features\Bootstrap;

use Behat\Gherkin\Node\TableNode;
use Doctrine\DBAL\ArrayParameterType;
use Doctrine\DBAL\Connection;
use Neos\ContentGraph\DoctrineDbalAdapter\ContentGraphTableNames;
use Neos\ContentGraph\DoctrineDbalAdapter\Domain\Projection\ContentStreamDbIds;
use Neos\ContentGraph\DoctrineDbalAdapter\HierarchyRelationQueryBuilder;
use PHPUnit\Framework\Assert;

/**
 * The feature trait to test the publishable changes API
 */
trait PublishableChangesTrait
{
    use CRTestSuiteRuntimeVariables;

    /**
     * @When I expect no publishable changes in :entryNodeIdSerialized
     * @When I expect the following publishable changes in :entryNodeIdSerialized:
     */
    public function iExpectPublishableChangesInNode(string $entryNodeIdSerialized, ?TableNode $expectedChanges = null): void
    {
        $workspace = $this->currentContentRepository->findWorkspaceByName($this->currentWorkspaceName);
        if ($workspace->isRootWorkspace()) {
            Assert::assertNull($expectedChanges);
            return;
        }
        $baseWorkspace = $this->currentContentRepository->findWorkspaceByName($workspace->baseWorkspaceName);

        /** @var Connection $dbal */
        $dbal = $this->getObject(Connection::class);
        $tableNames = ContentGraphTableNames::create($this->currentContentRepository->id);

        $baseDbIds = ContentStreamDbIds::fromArray($dbal->fetchFirstColumn(<<<SQL
        SELECT dbId from {$tableNames->contentStreamId()} WHERE id = :id
        SQL, ['id' => $baseWorkspace->currentContentStreamId->value]));

        $workspaceDbIds = ContentStreamDbIds::fromArray($dbal->fetchFirstColumn(<<<SQL
        SELECT dbId from {$tableNames->contentStreamId()} WHERE id = :id
        SQL, ['id' => $workspace->currentContentStreamId->value]));

        $forkPoint = $baseDbIds->commonForkPoint($workspaceDbIds);
        if ($forkPoint === null) {
            throw new \RuntimeException(sprintf('Must not happen'), 1775990037);
        }

        if ($forkPoint->equals($workspaceDbIds->current())) {
            throw new \RuntimeException(sprintf('Must not happen'), 1775990037);
        }

        $difference = $workspaceDbIds->difference($baseDbIds);

        $hierarchyHelper = new HierarchyRelationQueryBuilder($tableNames);

        $query = <<<SQL
        SELECT n.nodeaggregateid
        FROM {$tableNames->node()} n
                 INNER JOIN {$hierarchyHelper->selectHierarchyRowsForContentStream('WHERE h.dimensionspacepointhash = :dimensionSpacePointHash')} h
                    ON h.childnodeanchor = n.relationanchorpoint
        ORDER BY n.relationanchorpoint DESC
        SQL;

        $rows = $dbal->fetchAllAssociative(
            $query,
            [
                'dimensionSpacePointHash' => $this->currentDimensionSpacePoint->hash,
                'contentStreamDbIds' => $difference->toIntArray()
            ],
            [
                'contentStreamDbIds' => ArrayParameterType::INTEGER
            ]
        );

        Assert::assertSame(
            $expectedChanges?->getColumnsHash() ?? [],
            $rows
        );
    }
}
